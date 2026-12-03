"""Release stages. Each validates prerequisites through ReleaseState.begin()."""

from __future__ import annotations

import hashlib
import json
from collections.abc import Callable, Mapping
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from cartes import (
    appbundle,
    boundary,
    branding,
    build,
    config,
    executor,
    fetch,
    gatekeeper,
    gitcheck,
    inventory,
    legalassets,
    linkmap,
    locks,
    nativetest,
    notarize,
    package,
    publish,
    rights_review,
    sbom,
    sign,
    sparkle,
    vm,
)
from cartes.errors import ConfigError, IntegrityError, StateError
from cartes.fsutil import atomic_write_json, load_json, sha256_file
from cartes.runner import Runner
from cartes.schemas import validate
from cartes.state import STAGES, ReleaseState, StateStore, now
from cartes.toolchain import Toolchain, check_supported, detect


@dataclass
class Context:
    repo_root: Path
    runner: Runner
    env: Mapping[str, str]
    version: str
    launcher: vm.Launcher | None = None
    clock: vm.Clock | None = None
    arch: str = field(init=False)
    state_root: Path = field(init=False)

    def __post_init__(self) -> None:
        common = config.common(self.env)
        self.arch, self.state_root = common.arch, common.state_root
        if self.version:  # empty for commands that are not tied to a release
            config.parse_version(self.version)

    def _release(self) -> str:
        if not self.version:
            raise ConfigError("this command requires --version")
        return self.version

    def store(self) -> StateStore:
        return StateStore(self.state_root, self._release(), self.arch)

    def work(self) -> Path:
        return config.sign_root(self.env) / self._release() / self.arch


def _fresh_dir(path: Path) -> Path:
    if path.exists():
        build.remove_tree(path)
    path.mkdir(parents=True)
    return path


def _readable_by_build_user(path: Path) -> None:
    """Make build inputs readable (never writable) by the build account."""
    for p in [path, *path.rglob("*")]:
        if p.is_symlink():
            continue
        p.chmod(0o755 if p.is_dir() else (p.stat().st_mode | 0o444) & ~0o022)


# --------------------------------------------------------------------------- prepare


def prepare(ctx: Context, *, provisional: bool) -> dict[str, Any]:
    upstream = locks.load_upstream(ctx.repo_root)
    toolchain = locks.load_toolchain(ctx.repo_root)
    tc_arch = toolchain.for_arch(ctx.arch)
    upstream_version, _ = config.parse_version(ctx.version)
    if config.VERSION_RE.fullmatch(ctx.version) and upstream_version != upstream.upstream_version:
        raise ConfigError(
            f"version {ctx.version} does not match locked upstream {upstream.upstream_version}"
        )
    if toolchain.status != "verified" and not provisional:
        raise IntegrityError(
            "toolchain.lock.json is provisional; releases need a verified "
            "toolchain (use --provisional for an unreleasable test build)"
        )
    if provisional:
        commit = ctx.runner.run(["git", "rev-parse", "HEAD"], cwd=ctx.repo_root).stdout.strip()
        ci_checks: list[dict[str, str]] = []
    else:
        pub = config.publish(ctx.env)
        commit = gitcheck.clean_head(ctx.runner, ctx.repo_root)
        ci_checks = gitcheck.required_checks_passed(
            ctx.runner, pub.repo, commit, pub.required_checks
        )
    work = ctx.work()
    prep = work / "prepared"
    with ctx.store().open(create=True) as st:
        st.begin("prepared")
        prep.mkdir(parents=True, exist_ok=True)
        trees = fetch.fetch_all(ctx.runner, upstream, ctx.repo_root, prep)
        source_review = (
            rights_review.check(trees["skychart"]) if upstream.licenses_approved else None
        )
        laz = tc_arch.lazarus_source()
        fetch.fetch_git(ctx.runner, laz, prep / "sources" / "lazarus")
        fpc = tc_arch.fpc_source()
        if fpc is None:
            raise IntegrityError("complete corresponding source requires a locked FPC source")
        fpc_tree = prep / "sources" / "fpc"
        fetch.fetch_git(ctx.runner, fpc, fpc_tree, check_remote_ref=False)
        fetch.verify_license_files(fpc, fpc_tree)
        snaps = _fresh_dir(prep / "snapshots")
        outputs: dict[str, Path] = {}
        sources = []
        for src in [*upstream.sources, laz, fpc]:
            tree = prep / "sources" / src.name
            out = snaps / f"{src.name}-{src.commit}.tar.gz"
            digest = fetch.git_snapshot(
                ctx.runner, tree, src.commit, f"{src.name}-{src.commit[:12]}", out
            )
            outputs[f"snapshot:{src.name}"] = out
            sources.append(
                {"name": src.name, "url": src.url, "commit": src.commit, "snapshot_sha256": digest}
            )
        archive_hashes = fetch.fetch_archives(upstream.archives, prep / "cache", prep / "sources")
        for name, path in fetch.archive_source_snapshots(
            upstream.archives, prep / "cache", snaps
        ).items():
            outputs[f"snapshot:archive:{name}"] = path
        for name, tree in trees.items():
            fetch.apply_patches(ctx.runner, upstream.patches, ctx.repo_root / "patches", name, tree)
        identity = None
        if (trees["skychart"] / "skychart/cu_branding.pas").is_file():
            identity = branding.load(trees["skychart"])
            branding.validate_release_version(identity, ctx.version, upstream.upstream_version)
        elif config.PRODUCT_VERSION_RE.fullmatch(ctx.version):
            raise IntegrityError("product candidate requires its canonical branding unit")
        build_input = prep / "build-input.tar"
        fetch.tree_tarball(trees["skychart"], build_input, "skychart")
        outputs["build_input"] = build_input
        pkg = gitcheck.packaging_snapshot(
            ctx.runner, ctx.repo_root, commit, snaps / f"cartes-packaging-{commit}.tar.gz"
        )
        outputs["packaging_snapshot"] = pkg
        names = package.dist_names(ctx.version, ctx.arch, identity=identity)
        notices = prep / names["notices"]
        legal_payload = legalassets.collect(prep / "sources")
        notices.write_text(
            package.license_notices(upstream, trees)
            + "\n"
            + legalassets.full_notices(legal_payload)
        )
        outputs["legal_archive"] = legalassets.write_archive(
            legal_payload, prep / names["source"].replace("-source.tar.gz", "-legal.tar.gz")
        )
        source_snapshots = {
            key: path for key, path in outputs.items() if key.startswith("snapshot:")
        }
        outputs["source_archive"] = package.source_archive(
            prep / names["source"], ctx.version, source_snapshots, pkg, notices, identity=identity
        )
        outputs["source_notices"] = notices
        _readable_by_build_user(snaps)
        build_input.chmod(0o644)
        data = {
            "packaging_commit": commit,
            **({"product_identity": dict(identity.constants)} if identity is not None else {}),
            "provisional": provisional,
            "toolchain_status": toolchain.status,
            "ci": ci_checks,
            "sources": sources,
            "source_license_review": source_review,
            "archives": archive_hashes,
            "patches": [p.file for p in upstream.patches],
        }
        st.complete("prepared", outputs, data)
        return data


# --------------------------------------------------------------------------- build


def _vm_host(ctx: Context) -> tuple[vm.VMHost, locks.VMSpec, locks.ToolchainArch]:
    vcfg = config.vm(ctx.env)
    tc_lock = locks.load_toolchain(ctx.repo_root).for_arch(ctx.arch)
    if tc_lock.vm is None:
        raise ConfigError("toolchain.lock.json has no vm section for CARTES_BUILD_BACKEND=vm")
    host = vm.make_host(ctx.runner, tc_lock.vm, vcfg.root, vm.Resources(vcfg.cpus, vcfg.memory_gb))
    if ctx.launcher is not None:
        host.launcher = ctx.launcher
    if ctx.clock is not None:
        host.clock = ctx.clock
    return host, tc_lock.vm, tc_lock


def boundary_check(ctx: Context) -> list[boundary.Check]:
    profile = ctx.env.get("CARTES_NOTARY_PROFILE") or None
    if config.backend(ctx.env) == "vm":
        host, spec, tc_lock = _vm_host(ctx)
        golden = vm.ensure_golden(host, spec, tc_lock, ctx.repo_root)
        return vm.check_boundary(host, golden, ctx.version, profile)
    bcfg = config.build(ctx.env)
    return boundary.run_checks(
        ctx.runner, bcfg.build_user, bcfg.build_root / "home", notary_profile=profile
    )


def build_stage(ctx: Context, *, keep_vm: bool = False) -> dict[str, Any]:
    if config.backend(ctx.env) == "vm":
        return _build_vm(ctx, keep_vm=keep_vm)
    return _build_user(ctx)


def _build_log(work: Path) -> Path:
    log = work / "logs" / "build.log"
    log.parent.mkdir(parents=True, exist_ok=True)
    log.write_text("")
    return log


def _build_vm(ctx: Context, *, keep_vm: bool) -> dict[str, Any]:
    vcfg = config.vm(ctx.env)
    config.check_root_separation(
        vcfg.build_root, config.sign_root(ctx.env), ctx.state_root, vcfg.root
    )
    upstream = locks.load_upstream(ctx.repo_root)
    host, spec, tc_lock = _vm_host(ctx)
    golden = vm.ensure_golden(host, spec, tc_lock, ctx.repo_root)
    work = ctx.work()
    with ctx.store().open() as st:
        st.begin("built")
        log = _build_log(work)
        result = vm.build_in_vm(
            host,
            golden,
            version=ctx.version,
            arch=ctx.arch,
            upstream=upstream,
            tc_lock=tc_lock,
            build_input=st.output("prepared", "build_input"),
            host_out=_fresh_dir(vcfg.build_root / ctx.version / ctx.arch),
            log_path=log,
            https_pins=work / "prepared/sources/skychart/tests/https/expected.json",
            notary_profile=ctx.env.get("CARTES_NOTARY_PROFILE") or None,
            keep=keep_vm,
        )
        boundary_info = {
            "backend": "vm",
            "environment": result.golden,
            "checks": [c.as_dict() for c in result.checks],
            "vm": {
                "golden": result.golden,
                "clone": result.clone,
                "tart": spec.tart_version,
                "ipsw_build": spec.ipsw_build,
                "homebrew": spec.homebrew_version,
            },
        }
        if result.profile_import_driver is None:
            raise IntegrityError("VM build lacks the required native profile import driver")
        if result.native_star_report is None:
            raise IntegrityError("VM build lacks the required native free-star report")
        if result.optional_star_driver is None:
            raise IntegrityError("VM build lacks the required optional star acceptance driver")
        extra_outputs = {
            "link_map_archive": result.archive,
            "profile_import_driver": result.profile_import_driver,
            "native_star_report": result.native_star_report,
            "optional_star_driver": result.optional_star_driver,
        }
        from cartes.xplanet import source_inputs

        if source_inputs(upstream):
            if result.native_render_report is None:
                raise IntegrityError("VM build lacks the required native render report")
            extra_outputs["native_render_report"] = result.native_render_report
        from cartes.native import openssl_source

        if openssl_source(upstream) is not None:
            if result.native_https_report is None:
                raise IntegrityError("VM build lacks the required native HTTPS report")
            extra_outputs["native_https_report"] = result.native_https_report
        return _finish_build(
            ctx,
            st,
            upstream,
            tc_lock,
            result.toolchain,
            result.staged,
            boundary_info,
            log,
            extra_outputs=extra_outputs,
        )


def _build_user(ctx: Context) -> dict[str, Any]:
    bcfg = config.build(ctx.env)
    sroot = config.sign_root(ctx.env)
    config.check_root_separation(bcfg.build_root, sroot, ctx.state_root)
    checks = boundary_check(ctx)
    boundary.require_pass(checks)
    tc_lock = locks.load_toolchain(ctx.repo_root).for_arch(ctx.arch)
    upstream = locks.load_upstream(ctx.repo_root)
    ex = executor.BuildUserExecutor(bcfg.build_user, bcfg.build_root / "home")
    tc: Toolchain = detect(ctx.runner, executor.LocalExecutor(Path.home()), ctx.arch)
    check_supported(tc, tc_lock)
    work = ctx.work()
    with ctx.store().open() as st:
        st.begin("built")
        log = _build_log(work)
        paths = build.build_paths(bcfg.build_root, ctx.version, ctx.arch)
        lazdir = build.build_lazarus(
            ctx.runner,
            ex,
            paths.lazarus(tc_lock.lazarus_commit),
            tc_lock,
            st.output("prepared", "snapshot:lazarus"),
            tc,
            log,
        )
        staged = build.build_skychart(
            ctx.runner,
            ex,
            paths,
            upstream,
            tc_lock,
            st.output("prepared", "build_input"),
            lazdir,
            tc,
            log,
        )
        boundary_info = {
            "backend": "user",
            "environment": bcfg.build_user,
            "checks": [c.as_dict() for c in checks],
        }
        return _finish_build(ctx, st, upstream, tc_lock, tc, staged, boundary_info, log)


def _finish_build(
    ctx: Context,
    st: ReleaseState,
    upstream: locks.UpstreamLock,
    tc_lock: locks.ToolchainArch,
    tc: Toolchain,
    staged: Path,
    boundary_info: dict[str, Any],
    log: Path,
    extra_outputs: dict[str, Path] | None = None,
) -> dict[str, Any]:
    work = ctx.work()
    source = work / "prepared" / "sources" / "skychart"
    identity = branding.load(source)
    branding.validate_release_version(identity, ctx.version, upstream.upstream_version)
    cand = build.transfer_candidate(staged, work / "candidate" / identity.name)
    branding.apply_to_distribution(cand, identity)
    icon_report = None
    icon_summary = None
    icon_environment = None
    if identity.version is not None:
        from cartes import icons

        icon_output = _fresh_dir(work / "icon-export") / "approved"
        icon_summary = icons.install(
            ctx.runner,
            st.output("prepared", "packaging_snapshot"),
            cand,
            identity,
            icon_output,
        )
        icon_environment = icon_output / "environment.json"
        icon_report = work / "reports/product-icons.json"
        atomic_write_json(icon_report, icon_summary)
    legal_summary = legalassets.install(work / "prepared" / "sources", cand)
    legal_report = work / "reports" / "legal-assets.json"
    legal_report.parent.mkdir(parents=True, exist_ok=True)
    atomic_write_json(legal_report, legal_summary)
    plists = build.set_bundle_versions(cand, upstream.upstream_version, identity=identity)
    branding.validate_distribution(cand, expected=identity)
    build.seal_tree(cand)  # before the manifest, which records permissions
    entries = inventory.scan(cand)
    manifest = work / "candidate-manifest.json"
    inventory.write_manifest(cand, entries, manifest, {"kind": "candidate"})
    map_summary = linkmap.check(staged.parent / "linkmaps", cand)
    if map_summary["result"] != "pass":
        raise IntegrityError("candidate link-map gate failed: " + str(map_summary["errors"]))
    map_report = work / "reports" / "linkmaps.json"
    atomic_write_json(map_report, map_summary)
    source = work / "prepared" / "sources" / "skychart"
    document = sbom.generate(
        cand,
        upstream.raw,
        load_json(ctx.repo_root / "toolchain.lock.json"),
        load_json(source / "data/PROVENANCE.json"),
        map_summary,
        source / "LICENSES",
        version=ctx.version,
        product_identity=identity,
        created=now(),
    )
    sbom.validate(document, ctx.repo_root)
    sbom_path = (
        work / "prepared" / package.dist_names(ctx.version, ctx.arch, identity=identity)["sbom"]
    )
    atomic_write_json(sbom_path, document)

    data = {
        "sbom": {
            "result": "pass",
            "files": len(document["files"]),
            "packages": len(document["packages"]),
        },
        "legal_assets": legal_summary,
        "toolchain": tc.as_dict(),
        "lazarus_commit": tc_lock.lazarus_commit,
        "boundary": boundary_info,
        "candidate": {
            "file_count": sum(e.kind == "file" for e in entries),
            "macho_count": sum(e.macho for e in entries),
            "version_plists": plists,
        },
        "candidate_dir": str(cand),
        **({"product_icons": icon_summary} if icon_summary is not None else {}),
    }
    st.complete(
        "built",
        {
            "manifest": manifest,
            "build_log": log,
            "legal_assets_report": legal_report,
            "sbom": sbom_path,
            "link_map_report": map_report,
            **({"product_icons_report": icon_report} if icon_report is not None else {}),
            **(
                {"icon_export_environment": icon_environment}
                if icon_environment is not None
                else {}
            ),
            **(extra_outputs or {}),
        },
        data,
    )
    return data


# --------------------------------------------------------------------------- vm maintenance


def vm_provision(
    ctx: Context, *, force: bool, keep_failed: bool, clean: bool = False
) -> dict[str, Any]:
    host, spec, tc_lock = _vm_host(ctx)
    if clean:
        image = vm.ensure_clean(host, spec, ctx.repo_root, force=force, keep_failed=keep_failed)
    else:
        image = vm.ensure_golden(
            host, spec, tc_lock, ctx.repo_root, force=force, keep_failed=keep_failed
        )
    return image.as_dict()


def vm_status(ctx: Context) -> dict[str, Any]:
    host, spec, tc_lock = _vm_host(ctx)
    return vm.status(host, spec, tc_lock, ctx.repo_root)


def vm_clean(ctx: Context, *, goldens: bool) -> dict[str, Any]:
    host, spec, tc_lock = _vm_host(ctx)
    current = vm.golden_name(spec, tc_lock, ctx.repo_root)
    current_clean = vm.clean_name(spec, ctx.repo_root)
    return {
        "removed": vm.clean(host, current, goldens=goldens, current_clean=current_clean),
        "kept_golden": current,
        "kept_clean": current_clean,
    }


def _check_tree(
    manifest: Path, tree: Path, *, top_level: str | None = None
) -> list[inventory.Entry]:
    doc = load_json(manifest)
    expected = [
        inventory.Entry(
            e["path"], e["kind"], int(e["mode"], 8), e["size"], e["sha256"], e["macho"], e["target"]
        )
        for e in doc["entries"]
    ]
    actual = inventory.scan(tree, top_level=top_level) if top_level else inventory.scan(tree)
    diffs = inventory.compare_trees(expected, actual)
    if diffs:
        raise IntegrityError(f"{tree} differs from {manifest.name}: {diffs[:10]}")
    return actual


# --------------------------------------------------------------------------- test


def test_stage(
    ctx: Context, report: Path | None, *, ask: Callable[[str], str] | None = input
) -> dict[str, Any]:
    """Structural checks plus a native candidate report.

    Without --report (vm backend) the native test runs in a throwaway clone of the golden
    image with a visible window; ask=None runs only its automated part, which never
    completes the stage.
    """
    if report is None and ctx.env.get("CARTES_BUILD_BACKEND") != "vm":
        raise ConfigError("test requires --report unless CARTES_BUILD_BACKEND=vm")
    with ctx.store().open() as st:
        st.begin("tested")
        manifest = st.output("built", "manifest")
        cand = Path(st.data("built")["candidate_dir"])
        entries = _check_tree(manifest, cand)
        branding.validate_distribution(
            cand, expected=branding.load(ctx.work() / "prepared/sources/skychart")
        )
        checks = nativetest.structural_checks(ctx.runner, cand, entries, ctx.arch)
        failed = [c for c in checks if c.result != "pass"]
        if failed:
            raise IntegrityError(
                "structural checks failed: " + "; ".join(f"{c.name}: {c.detail}" for c in failed)
            )
        from cartes import https_native
        from cartes.native import openssl_source

        https_check = None
        if openssl_source(locks.load_upstream(ctx.repo_root)) is not None:
            try:
                evidence = st.output("built", "native_https_report")
            except KeyError as error:
                raise IntegrityError("build lacks required native HTTPS evidence") from error
            summary = https_native.validate_export(
                evidence.parent,
                ctx.work() / "prepared/sources/skychart/tests/https/expected.json",
            )
            https_check = {
                "name": "network.https_pins",
                "kind": "automated",
                "result": "pass",
                "detail": json.dumps(summary, sort_keys=True),
            }
        star_check = None
        optional_driver = None
        if ctx.env.get("CARTES_BUILD_BACKEND") == "vm":
            from cartes import star_catalog_native

            try:
                star_evidence = st.output("built", "native_star_report")
                optional_driver = st.output("built", "optional_star_driver")
            except KeyError as error:
                raise IntegrityError(
                    "build lacks required native star evidence or optional driver"
                ) from error
            from cartes import optional_star_native

            optional_star_native.validate_driver(optional_driver)
            star_summary = star_catalog_native.validate_export(star_evidence.parent)
            star_check = {
                "name": "catalog.free_default",
                "kind": "automated",
                "result": "pass",
                "detail": json.dumps(star_summary, sort_keys=True),
            }
        generated = report is None
        if report is None:
            if optional_driver is None:
                raise IntegrityError("native candidate check requires its optional star driver")
            report = _vm_candidate_report(
                ctx,
                cand,
                sha256_file(manifest),
                ask,
                st.output("built", "profile_import_driver"),
                optional_driver,
            )
        if star_check is not None:
            document = load_json(report)
            from cartes import optional_star_native

            optional_star_native.require_report_check(document)
            matches = [c for c in document["checks"] if c["name"] == star_check["name"]]
            if matches and matches != [star_check]:
                raise IntegrityError("native free-star report differs from the build evidence")
            if not matches:
                document["checks"].append(star_check)
            validate(
                "native-test", document, ctx.repo_root, label="catalog-augmented native report"
            )
            report = ctx.work() / "reports/native-candidate.json"
            report.parent.mkdir(parents=True, exist_ok=True)
            atomic_write_json(report, document)
        if https_check is not None:
            document = load_json(report)
            matches = [c for c in document["checks"] if c["name"] == https_check["name"]]
            if matches and matches != [https_check]:
                raise IntegrityError("native HTTPS report differs from the build evidence")
            if not matches:
                document["checks"].append(https_check)
            validate("native-test", document, ctx.repo_root, label="HTTPS-augmented native report")
            report = ctx.work() / "reports/native-candidate.json"
            report.parent.mkdir(parents=True, exist_ok=True)
            atomic_write_json(report, document)
        if generated and ask is None:
            doc = load_json(report)
            return {
                "automated_only": True,
                "report": str(report),
                "checks": [
                    {"name": c["name"], "result": c["result"], "detail": c.get("detail", "")}
                    for c in doc["checks"]
                ],
                "note": "manual checks not run; the tested stage is not complete",
            }
        summary = nativetest.import_report(
            report,
            ctx.repo_root,
            kind="candidate",
            subject_sha256=sha256_file(manifest),
            arch=ctx.arch,
        )
        kept = ctx.work() / "reports" / "native-candidate.json"
        if report.resolve() != kept.resolve():
            package.copy_into(report, kept.parent).replace(kept)
        data = {"structural": [c.as_dict() for c in checks], "native": summary}
        st.complete("tested", {"native_report": kept}, data)
        return data


def upstream_profile_baseline(ctx: Context) -> Path:
    """Require the retained, byte-pinned upstream candidate; never a host user profile."""
    pin = load_json(ctx.repo_root / "config/upstream-profile-baseline.json")
    version = str(pin["version"])
    config.parse_version(version)
    work = config.sign_root(ctx.env) / version / ctx.arch
    manifest = work / "candidate-manifest.json"
    if not manifest.is_file():
        raise IntegrityError(
            "missing retained upstream profile baseline manifest: " + str(manifest)
        )
    doc = load_json(manifest)
    digest = hashlib.sha256(
        json.dumps(doc["entries"], sort_keys=True, separators=(",", ":")).encode()
    ).hexdigest()
    if digest != pin["entries_sha256"]:
        raise IntegrityError("upstream profile baseline manifest differs from its pinned entries")
    candidate = work / "candidate" / build.DIST_DIR_NAME
    _check_tree(manifest, candidate)
    return candidate


def _vm_candidate_report(
    ctx: Context,
    cand: Path,
    subject: str,
    ask: Callable[[str], str] | None,
    import_driver: Path,
    optional_driver: Path,
) -> Path:
    host, spec, tc_lock = _vm_host(ctx)
    baseline = upstream_profile_baseline(ctx)
    clean = vm.find_golden(host, vm.clean_name(spec, ctx.repo_root))
    if clean is None:
        raise IntegrityError("existing-profile check requires the provisioned clean test image")
    golden = vm.ensure_golden(host, spec, tc_lock, ctx.repo_root)
    identity = branding.read_distribution_identity(cand)
    doc = vm.candidate_test(host, golden, ctx.version, cand, subject, ask, identity=identity)
    profile = vm.existing_profile_test(
        host, clean, ctx.version, cand, baseline, identity=identity, import_driver=import_driver
    )
    doc["checks"].append({**profile.as_dict(), "kind": "automated"})
    from cartes import star_catalog_render

    render = star_catalog_render.candidate_check(
        host, golden, ctx.version, cand, identity, ctx.work() / "reports/free-star-render"
    )
    doc["checks"].append({**render.as_dict(), "kind": "automated"})
    from cartes import optional_star_native

    optional = optional_star_native.candidate_check(
        host,
        golden,
        ctx.version,
        cand,
        identity,
        optional_driver,
        ctx.work() / "reports/optional-star-catalog",
    )
    doc["checks"].append({**optional.as_dict(), "kind": "automated"})
    validate("native-test", doc, ctx.repo_root, label="VM candidate report")
    out = ctx.work() / "reports" / "native-candidate.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    atomic_write_json(out, doc)
    required = {
        "launch.skychart",
        "no_crash_report",
        "launch.with_existing_upstream_profile",
        "render.free_default_stars",
        "catalog.optional_original",
    }
    automated = {c["name"]: c for c in doc["checks"] if c["kind"] == "automated"}
    missing = required - automated.keys()
    failed = [c for c in automated.values() if c["result"] != "pass"]
    if missing or failed:
        details = ["missing " + name for name in sorted(missing)]
        details += [c["name"] + ": " + c.get("detail", c["result"]) for c in failed]
        raise IntegrityError(
            "native automated checks failed: " + "; ".join(details) + "; report: " + str(out)
        )
    return out


# --------------------------------------------------------------------------- sign


def sign_stage(ctx: Context) -> dict[str, Any]:
    scfg = config.sign(ctx.env)
    entitlements = ctx.repo_root / "config" / "entitlements.plist"
    with ctx.store().open() as st:
        st.begin("signed")
        name = sign.validate_identity(ctx.runner, scfg.identity, scfg.team_id)
        cand = Path(st.data("built")["candidate_dir"])
        _check_tree(st.output("built", "manifest"), cand)
        signed = _fresh_dir(ctx.work() / "signed") / cand.name
        ctx.runner.run(["/usr/bin/ditto", str(cand), str(signed)])
        if signed.exists():
            build.unseal_tree(signed)  # the candidate is sealed; signing writes signatures
        if appbundle.enabled(ctx.version):
            identity = branding.load(ctx.work() / "prepared/sources/skychart")
            branding.validate_distribution(signed, expected=identity)
            app = appbundle.embed(ctx.runner, signed, identity)
            if sparkle.enabled(ctx.version):
                sparkle.install(ctx.work() / "prepared/sources", app, ctx.version, ctx.repo_root)
        entries = inventory.scan(signed)
        order = sign.sign_tree(ctx.runner, signed, entries, scfg.identity, entitlements)
        checks = sign.verify_tree(ctx.runner, signed, order, scfg.team_id)
        failed = [c for c in checks if c.result != "pass"]
        if failed:
            raise IntegrityError(
                "signature verification failed: "
                + "; ".join(f"{c.name}: {c.detail}" for c in failed[:10])
            )
        manifest = ctx.work() / "signed-manifest.json"
        inventory.write_manifest(signed, inventory.scan(signed), manifest, {"kind": "signed"})
        data = {
            "identity_sha1": scfg.identity,
            "identity_name": name,
            "team_id": scfg.team_id,
            "entitlements_sha256": sha256_file(entitlements),
            "signed_items": len(order),
            "checks": [c.as_dict() for c in checks],
            "signed_dir": str(signed),
        }
        st.complete("signed", {"manifest": manifest}, data)
        return data


# --------------------------------------------------------------------------- notarize


def notarize_stage(ctx: Context, *, dry_run: bool) -> dict[str, Any]:
    scfg = config.sign(ctx.env)
    ncfg = config.notary(ctx.env)
    identity = (
        branding.load(ctx.work() / "prepared/sources/skychart")
        if config.PRODUCT_VERSION_RE.fullmatch(ctx.version)
        else None
    )
    names = package.dist_names(ctx.version, ctx.arch, identity=identity)
    with ctx.store().open() as st:
        if dry_run:
            for earlier in STAGES[: STAGES.index("notarized")]:
                st.stage(earlier)
            return {
                "dry_run": True,
                "would_submit": ["app zip", names["dmg"]],
                "profile": ncfg.profile,
            }
        st.begin("notarized")
        if st.data("signed")["identity_sha1"] != scfg.identity:
            raise StateError("signing identity changed since the signed stage")
        signed = Path(st.data("signed")["signed_dir"])
        signed_manifest = st.output("signed", "manifest")
        _check_tree(signed_manifest, signed)
        # Resume in-flight submissions only for the same signed build; anything recorded for
        # an earlier build (and its workspace) is discarded.
        scratch = st.scratch()
        signed_key = st.stage("signed")["outputs"]["manifest"]["sha256"]
        if scratch.get("notary_input") != signed_key:
            scratch.pop("notary", None)
            scratch.pop("dmg_sha256", None)
            scratch["notary_input"] = signed_key
            st.save()
        work = ctx.work() / "notarized" if _resumable(st) else _fresh_dir(ctx.work() / "notarized")
        work.mkdir(parents=True, exist_ok=True)
        stapled = work / signed.name
        if not stapled.exists():
            ctx.runner.run(["/usr/bin/ditto", str(signed), str(stapled)])
        _check_same_code(signed_manifest, stapled)
        logs = ctx.work() / "logs"
        logs.mkdir(parents=True, exist_ok=True)
        results = []
        zip_path = work / "app-notarization.zip"
        if not zip_path.exists():
            package.notarization_zip(ctx.runner, stapled, zip_path)
        results.append(notarize.notarize(ctx.runner, st, "app", zip_path, ncfg.profile, logs))
        for app in sorted(stapled.glob("*.app")):
            notarize.staple(ctx.runner, app)
        stapled_manifest = ctx.work() / "stapled-manifest.json"
        inventory.write_manifest(
            stapled, inventory.scan(stapled), stapled_manifest, {"kind": "stapled"}
        )
        dmg = work / names["dmg"]
        dmg_key = st.scratch().get("dmg_sha256")
        if not (dmg.exists() and dmg_key and sha256_file(dmg) == dmg_key):
            package.create_dmg(
                ctx.runner, stapled, dmg, ctx.version, ctx.arch, names["source"], identity=identity
            )
            ctx.runner.run(
                ["/usr/bin/codesign", "--force", "--timestamp", "--sign", scfg.identity, str(dmg)]
            )
            check = sign.verify_signature(ctx.runner, dmg, scfg.team_id)
            if check.result != "pass" and "hardened runtime" not in check.detail:
                raise IntegrityError(f"DMG signature invalid: {check.detail}")
            st.scratch()["dmg_sha256"] = sha256_file(dmg)
            st.save()
        results.append(notarize.notarize(ctx.runner, st, "dmg", dmg, ncfg.profile, logs))
        notarize.staple(ctx.runner, dmg)
        data = {"notarization": results, "stapled_dir": str(stapled)}
        st.complete("notarized", {"dmg": dmg, "stapled_manifest": stapled_manifest}, data)
        return data


def _check_same_code(manifest: Path, tree: Path) -> None:
    """Every Mach-O in tree must be byte-identical to the signed build (stapling adds
    tickets but never changes Mach-O files), so a stale workspace can never be notarized."""
    doc = load_json(manifest)
    stale = [
        e["path"]
        for e in doc["entries"]
        if e["macho"]
        and (not (tree / e["path"]).is_file() or sha256_file(tree / e["path"]) != e["sha256"])
    ]
    if stale:
        raise IntegrityError(f"{tree} does not contain the signed build: {stale[:5]}")


def _resumable(st: ReleaseState) -> bool:
    return bool(st.scratch().get("notary"))


# --------------------------------------------------------------------------- verify


def verify_stage(
    ctx: Context, report: Path | None, *, ask: Callable[[str], str] | None = input
) -> dict[str, Any]:
    """Host-side Gatekeeper/staple/content checks plus the final native report.

    Without --report (vm backend) the final test runs in a clone of the clean test image
    (no developer tools) with a visible window; ask=None runs only its automated part,
    which never completes the stage.
    """
    if report is None and ctx.env.get("CARTES_BUILD_BACKEND") != "vm":
        raise ConfigError("verify requires --report unless CARTES_BUILD_BACKEND=vm")
    scfg = config.sign(ctx.env)
    upstream = locks.load_upstream(ctx.repo_root)
    identity = (
        branding.load(ctx.work() / "prepared/sources/skychart")
        if config.PRODUCT_VERSION_RE.fullmatch(ctx.version)
        else None
    )
    names = package.dist_names(ctx.version, ctx.arch, identity=identity)
    with ctx.store().open() as st:
        st.begin("verified")
        dmg = st.output("notarized", "dmg")
        checks: list[boundary.Check] = []
        notarize.validate_staple(ctx.runner, dmg)
        checks.append(boundary.Check("stapler:dmg", "pass", "ticket validates"))
        checks.append(gatekeeper.assess(ctx.runner, dmg, kind="open"))
        stapled_manifest = st.output("notarized", "stapled_manifest")
        candidate_dir = Path(st.data("built")["candidate_dir"])
        standalone = appbundle.enabled(ctx.version)
        with package.mounted(ctx.runner, dmg) as mnt:
            if standalone:
                if identity is None:
                    raise IntegrityError("standalone image lacks a verified identity")
                main = identity.applications[0].bundle_name
                if sorted(app.name for app in mnt.glob("*.app")) != [main]:
                    raise IntegrityError("standalone image must contain one top-level application")
                _check_tree(stapled_manifest, mnt, top_level=main)
                apps = [mnt / main]
            else:
                _check_tree(stapled_manifest, mnt / candidate_dir.name)
                apps = sorted((mnt / candidate_dir.name).glob("*.app"))
            checks.append(boundary.Check("dmg_contents", "pass", "match stapled manifest"))
            for app in apps:
                checks.append(gatekeeper.assess(ctx.runner, app, kind="execute"))
                checks.append(sign.verify_signature(ctx.runner, app, scfg.team_id, deep=True))
                notarize.validate_staple(ctx.runner, app)
                checks.append(boundary.Check(f"stapler:{app.name}", "pass", "ticket validates"))
        failed = [c for c in checks if c.result != "pass"]
        if failed:
            raise IntegrityError(
                "verification failed: " + "; ".join(f"{c.name}: {c.detail}" for c in failed)
            )
        if report is None:
            report = _vm_final_report(ctx, dmg, ask, identity=identity)
            if ask is None:
                doc = load_json(report)
                return {
                    "automated_only": True,
                    "report": str(report),
                    "checks": [c.as_dict() for c in checks],
                    "native": [
                        {"name": c["name"], "result": c["result"], "detail": c.get("detail", "")}
                        for c in doc["checks"]
                    ],
                    "operator_toolchain_present": doc["operator_toolchain_present"],
                    "note": "manual checks not run; the verified stage is not complete",
                }
        final = nativetest.import_report(
            report, ctx.repo_root, kind="final", subject_sha256=sha256_file(dmg), arch=ctx.arch
        )
        dist = _fresh_dir(ctx.work() / "dist")
        legal_outputs = package.copy_prepared_legal_assets(
            {
                key: st.output("prepared", key)
                for key in ("source_notices", "source_archive", "legal_archive")
            },
            dist,
        )
        notices, source = legal_outputs["notices"], legal_outputs["source"]
        stapled = Path(st.data("notarized")["stapled_dir"])
        _check_tree(st.output("notarized", "stapled_manifest"), stapled)
        source_tree = ctx.work() / "prepared" / "sources" / "skychart"
        final_sbom = sbom.generate(
            stapled,
            upstream.raw,
            load_json(ctx.repo_root / "toolchain.lock.json"),
            load_json(source_tree / "data/PROVENANCE.json"),
            load_json(st.output("built", "link_map_report")),
            source_tree / "LICENSES",
            version=ctx.version,
            created=now(),
            kind="final",
            product_identity=identity,
            original_distribution=candidate_dir if standalone else None,
        )
        sbom.validate(final_sbom, ctx.repo_root)
        sbom_file = dist / names["sbom"]
        atomic_write_json(sbom_file, final_sbom)
        dmg_copy = package.copy_into(dmg, dist)
        sums = package.checksums(
            [dmg_copy, sbom_file, *legal_outputs.values()], dist / names["sums"]
        )

        kept = ctx.work() / "reports" / "native-final.json"
        if report.resolve() != kept.resolve():
            package.copy_into(report, kept.parent).replace(kept)
        outputs = {
            "dmg": dmg_copy,
            "source": source,
            "notices": notices,
            "legal_archive": legal_outputs["legal_archive"],
            "sbom": sbom_file,
            "sums": sums,
            "native_final_report": kept,
        }
        data: dict[str, Any] = {"checks": [c.as_dict() for c in checks], "native_final": final}
        if update_signing := sparkle.signing_settings(ctx.repo_root, ctx.version):
            runtime = next((a for a in upstream.archives if a.name == "sparkle-runtime"), None)
            if runtime is None or runtime.format != "sparkle-framework":
                raise IntegrityError("the release lock is missing the Sparkle runtime archive")
            cache = ctx.work() / "prepared/cache"
            cached_runtime = cache / f"{runtime.name}-{runtime.version}-{runtime.sha256[:12]}"
            data["sparkle_ed_signature"] = sparkle.sign_update(
                ctx.runner, cached_runtime, runtime.sha256, dmg_copy, update_signing
            )
        st.complete("verified", outputs, data)
        return data


def _vm_final_report(
    ctx: Context,
    dmg: Path,
    ask: Callable[[str], str] | None,
    *,
    identity: branding.Identity | None = None,
) -> Path:
    host, spec, _ = _vm_host(ctx)
    clean = vm.ensure_clean(host, spec, ctx.repo_root)
    doc = vm.final_test(host, clean, ctx.version, dmg, sha256_file(dmg), ask, identity=identity)
    validate("native-test", doc, ctx.repo_root, label="VM final report")
    out = ctx.work() / "reports" / "native-final.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    atomic_write_json(out, doc)
    return out


# --------------------------------------------------------------------------- publish


def _require_license_clearance(repo_root: Path, prepared: dict[str, Any] | None = None) -> None:
    """Public releases wait until the license review is closed (docs/licenses.md)."""
    lock = locks.load_upstream(repo_root)
    open_items = [i["component"] for i in lock.raw["license_review"] if i["status"] == "open"]
    if open_items:
        raise StateError(
            "license review has open items: " + "; ".join(open_items) + " (see docs/licenses.md)"
        )
    unresolved = [
        v["path"]
        for v in lock.raw["vendored_binaries"]
        if v["corresponding_source"].startswith("UNRESOLVED")
    ]
    if unresolved:
        raise StateError("corresponding source is UNRESOLVED for: " + ", ".join(unresolved))
    if not lock.licenses_approved or any(
        not item.get("evidence") for item in lock.raw["license_review"]
    ):
        raise StateError("each license review item requires approval and provenance evidence")
    if prepared is not None:
        source_commit = lock.source("skychart").commit
        source_commits = [
            row["commit"] for row in prepared.get("sources", []) if row["name"] == "skychart"
        ]
        proof = prepared.get("source_license_review") or {}
        if source_commits != [source_commit] or set(proof.get("sha256", {})) != set(
            rights_review.SOURCE_FILES
        ):
            raise StateError("prepared inputs do not match the approved source license review")


def publish_stage(ctx: Context, *, dry_run: bool, notes_file: Path | None = None) -> dict[str, Any]:
    reviewed_notes = None
    if notes_file is not None:
        try:
            reviewed_notes = notes_file.read_text(encoding="utf-8")
        except (OSError, UnicodeError) as exc:
            raise ConfigError(f"cannot read UTF-8 release notes from {notes_file}") from exc
        if not reviewed_notes.strip():
            raise ConfigError(f"release notes are empty: {notes_file}")
    pcfg = config.publish(ctx.env)
    tag = f"v{ctx.version}"
    with ctx.store().open() as st:
        for earlier in STAGES[: STAGES.index("published")]:
            st.stage(earlier)
        prepared = st.data("prepared")
        if prepared["provisional"] or prepared["toolchain_status"] != "verified":
            raise StateError("provisional builds cannot be published")
        _require_license_clearance(ctx.repo_root, prepared)
        if sparkle.signing_settings(ctx.repo_root, ctx.version) and not st.data("verified").get(
            "sparkle_ed_signature"
        ):
            raise StateError("the verified disk image is missing its Sparkle signature")
        assets = [
            publish.Asset(st.output("verified", k), st.stage("verified")["outputs"][k]["sha256"])
            for k in ("dmg", "source", "notices", "legal_archive", "sbom", "sums")
        ]
        notes = ctx.work() / "release-notes.md"
        if not dry_run:
            notes.write_text(
                reviewed_notes
                if reviewed_notes is not None
                else release_notes(
                    ctx.version,
                    prepared,
                    identity=branding.load(ctx.work() / "prepared/sources/skychart")
                    if config.PRODUCT_VERSION_RE.fullmatch(ctx.version)
                    else None,
                ),
                encoding="utf-8",
            )
            st.begin("published")
        result = publish.publish(
            ctx.runner,
            pcfg.repo,
            tag,
            prepared["packaging_commit"],
            assets,
            notes,
            dry_run=dry_run,
            replace_draft_notes=notes_file is not None,
        )
        if dry_run:
            return result
        record = evidence(ctx, st, pcfg.repo, assets, result["urls"])
        out = ctx.repo_root / "releases" / ctx.version / f"{ctx.arch}.json"
        atomic_write_json(out, record)
        st.complete("published", {"evidence": out}, {"urls": result["urls"]})
        return {**result, "evidence": str(out)}


def release_notes(
    version: str, prepared: dict[str, Any], *, identity: branding.Identity | None = None
) -> str:
    srcs = "\n".join(f"- {s['name']}: `{s['commit']}`" for s in prepared["sources"])
    if config.PRODUCT_VERSION_RE.fullmatch(version):
        if identity is None or identity.version != version:
            raise IntegrityError("release notes require the matching canonical product identity")
        return (
            f"{identity.name} {version} — draft for owner review\n\n"
            f"{identity.name} is a modified version of SkyChart; not endorsed by its authors. "
            f"{identity.constants['AboutAttribution']}\n\n"
            f"Upstream source version: {identity.constants['ProductUpstreamVersion']}. "
            "The combined application is GPL-3.0-or-later. Full source, license texts, "
            "data provenance and credits accompany the candidate.\n\n"
            f"Support and source requests: {identity.constants['ProductSupportURL']}\n\n"
            f"Packaging commit: `{prepared['packaging_commit']}`\n\nSources:\n{srcs}\n\n"
            "This draft does not assert completion of manual tests or release approval. "
            "The icon, About text, release notes and DMG README await owner review.\n"
        )
    return (
        f"Independent macOS build of SkyChart / Cartes du Ciel {version}.\n\n"
        "This package is not an official upstream release and is not endorsed by the "
        "SkyChart author.\n\n"
        f"Packaging commit: `{prepared['packaging_commit']}`\n\nSources:\n{srcs}\n\n"
        "The matching source archive, license notices, and SHA-256 checksums are "
        "attached. Release evidence is committed under `releases/`.\n"
    )


def evidence(
    ctx: Context, st: ReleaseState, repo: str, assets: list[publish.Asset], urls: dict[str, str]
) -> dict[str, Any]:
    prepared, built = st.data("prepared"), st.data("built")
    tc = built["toolchain"]
    record = {
        "schema_version": 1,
        "version": ctx.version,
        "architecture": ctx.arch,
        "packaging": {"repository": repo, "commit": prepared["packaging_commit"]},
        "sources": prepared["sources"],
        "ci": {"commit": prepared["packaging_commit"], "checks": prepared["ci"]},
        "native_environment": {
            "arch": ctx.arch,
            "macos": tc["macos"],
            "developer_tools_kind": tc["developer_tools_kind"],
            "developer_tools": tc["developer_tools"],
            "macos_sdk": tc["macos_sdk"],
            "fpc": tc["fpc"],
            "fpc_sha256": tc["fpc_sha256"],
            "lazarus_commit": built["lazarus_commit"],
        },
        "build_boundary": {
            "backend": built["boundary"]["backend"],
            "environment": built["boundary"]["environment"],
            "checks": [
                {"name": c["name"], "result": c["result"]} for c in built["boundary"]["checks"]
            ],
        },
        "candidate": {
            "manifest_sha256": st.stage("built")["outputs"]["manifest"]["sha256"],
            "file_count": built["candidate"]["file_count"],
            "macho_count": built["candidate"]["macho_count"],
        },
        "native_tests": {
            "candidate": st.data("tested")["native"],
            "final": st.data("verified")["native_final"],
        },
        "signing": {
            k: st.data("signed")[k] for k in ("identity_sha1", "team_id", "entitlements_sha256")
        },
        "notarization": st.data("notarized")["notarization"],
        "verification": [
            {"name": c["name"], "result": c["result"]} for c in st.data("verified")["checks"]
        ],
        "distribution": [
            {"name": a.name, "size": a.path.stat().st_size, "sha256": a.sha256, "url": urls[a.name]}
            for a in assets
        ],
        "stages": {s: st.stage(s)["completed_at"] for s in STAGES if s != "published"}
        | {"published": now()},
        "retries": [
            h["event"]
            for h in st.doc.get("history", [])
            if h["event"].startswith(("begin", "resume"))
        ],
    }
    if update_signature := st.data("verified").get("sparkle_ed_signature"):
        dmg_name = st.output("verified", "dmg").name
        asset = next(item for item in record["distribution"] if item["name"] == dmg_name)
        asset["sparkle_ed_signature"] = update_signature
    if config.PRODUCT_VERSION_RE.fullmatch(ctx.version):
        identity = branding.load(ctx.work() / "prepared/sources/skychart")
        branding.validate_release_version(
            identity, ctx.version, locks.load_upstream(ctx.repo_root).upstream_version
        )
        record["product"] = branding.release_record(identity)
    validate("release", record, ctx.repo_root, label="release evidence")
    return record


def status(ctx: Context) -> dict[str, Any]:
    with ctx.store().open() as st:
        return {s: st.doc["stages"].get(s, {}).get("completed_at", "pending") for s in STAGES}
