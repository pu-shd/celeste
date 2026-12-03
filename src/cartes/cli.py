"""Command line interface used by scripts/*.sh."""

from __future__ import annotations

import argparse
import json
import logging
import os
import sys
from pathlib import Path
from typing import Any

from cartes import gatekeeper, locks, nativetest, stages, upstream
from cartes.boundary import Check
from cartes.errors import CartesError
from cartes.fsutil import atomic_write_json, sha256_file
from cartes.runner import SubprocessRunner
from cartes.schemas import validate

REPO_ROOT = Path(__file__).resolve().parents[2]


def _emit(result: Any) -> None:
    print(json.dumps(result, indent=2, sort_keys=True))


def cmd_validate(args: argparse.Namespace) -> Any:
    up = locks.load_upstream(args.repo_root)
    tc = locks.load_toolchain(args.repo_root)
    from cartes.fetch import check_patch_set

    check_patch_set(up.patches, args.repo_root / "patches")
    records = sorted((args.repo_root / "releases").glob("*/*.json"))
    for rec in records:
        validate("release", json.loads(rec.read_text()), args.repo_root, label=str(rec))
    return {
        "upstream_version": up.upstream_version,
        "toolchain_status": tc.status,
        "patches": len(up.patches),
        "release_records": len(records),
        "result": "valid",
    }


def cmd_verify_inputs(args: argparse.Namespace) -> Any:
    """Fetch every pinned input, verify it, and apply patches. Executes nothing fetched."""
    import tempfile

    from cartes import fetch, rights_review

    runner = SubprocessRunner()
    up = locks.load_upstream(args.repo_root)
    tc = locks.load_toolchain(args.repo_root).for_arch("arm64")
    laz_ref = tc.lazarus_ref
    laz_commit = fetch.resolve_remote_ref(runner, tc.lazarus_url, laz_ref)
    if laz_commit != tc.lazarus_commit:
        raise CartesError(f"{laz_ref} resolves to {laz_commit}, lock pins {tc.lazarus_commit}")
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        trees = fetch.fetch_all(runner, up, args.repo_root, work)
        source_review = rights_review.check(trees["skychart"]) if up.licenses_approved else None
        snapshots = {}
        for src in up.sources:
            snapshots[src.name] = fetch.git_snapshot(
                runner, trees[src.name], src.commit, src.name, work / f"{src.name}.tar.gz"
            )
        for name, tree in trees.items():
            fetch.apply_patches(runner, up.patches, args.repo_root / "patches", name, tree)
        fetch.fetch_archives(up.archives, work / "cache", work / "sources")
    return {
        "sources": {s.name: s.commit for s in up.sources},
        "snapshots": snapshots,
        "source_license_review": source_review,
        "lazarus": laz_commit,
        "patches_applied": len(up.patches),
        "vendored_verified": len(up.vendored),
        "result": "verified",
    }


def cmd_check_published(args: argparse.Namespace) -> Any:
    """Download every asset named in committed release records and compare hashes."""
    import tempfile

    runner = SubprocessRunner()
    checked = []
    for rec_path in sorted((args.repo_root / "releases").glob("*/*.json")):
        rec = json.loads(rec_path.read_text())
        validate("release", rec, args.repo_root, label=str(rec_path))
        repo, tag = rec["packaging"]["repository"], f"v{rec['version']}"
        with tempfile.TemporaryDirectory() as tmp:
            for asset in rec["distribution"]:
                runner.run(
                    [
                        "gh",
                        "release",
                        "download",
                        tag,
                        "--repo",
                        repo,
                        "--pattern",
                        asset["name"],
                        "--dir",
                        tmp,
                    ]
                )
                path = Path(tmp) / asset["name"]
                if sha256_file(path) != asset["sha256"] or path.stat().st_size != asset["size"]:
                    raise CartesError(f"{tag}/{asset['name']} does not match {rec_path}")
                checked.append(f"{tag}/{asset['name']}")
    return {
        "records": len(list((args.repo_root / "releases").glob("*/*.json"))),
        "assets_verified": checked,
    }


def _ctx(args: argparse.Namespace) -> stages.Context:
    return stages.Context(args.repo_root, SubprocessRunner(), os.environ, args.version)


def cmd_stage(args: argparse.Namespace) -> Any:
    ctx = _ctx(args)
    match args.stage:
        case "prepare":
            return stages.prepare(ctx, provisional=args.provisional)
        case "boundary-check":
            checks = stages.boundary_check(ctx)
            result = [c.as_dict() for c in checks]
            if any(c.result != "pass" for c in checks) or not checks:
                _emit(result)
                raise CartesError("build credential boundary check failed")
            return result
        case "build":
            return stages.build_stage(ctx, keep_vm=args.keep_vm)
        case "test":
            report = _required_report(args) if args.report else None
            return stages.test_stage(ctx, report, ask=None if args.automated_only else input)
        case "sign":
            return stages.sign_stage(ctx)
        case "notarize":
            return stages.notarize_stage(ctx, dry_run=args.dry_run)
        case "verify":
            report = _required_report(args) if args.report else None
            return stages.verify_stage(ctx, report, ask=None if args.automated_only else input)
        case "publish":
            return stages.publish_stage(ctx, dry_run=args.dry_run, notes_file=args.notes_file)
        case "status":
            return stages.status(ctx)
    raise CartesError(f"unknown stage {args.stage}")


def cmd_vm(args: argparse.Namespace) -> Any:
    ctx = stages.Context(args.repo_root, SubprocessRunner(), os.environ, "")
    match args.vm_command:
        case "vm-provision":
            return stages.vm_provision(
                ctx, force=args.force, keep_failed=args.keep_failed, clean=args.clean
            )
        case "vm-status":
            return stages.vm_status(ctx)
        case "vm-clean":
            return stages.vm_clean(ctx, goldens=args.goldens)
    raise CartesError(f"unknown command {args.vm_command}")


def _required_report(args: argparse.Namespace) -> Path:
    if not args.report:
        raise CartesError(f"{args.stage} requires --report <native test report JSON>")
    path = Path(args.report)
    if not path.is_file():
        raise CartesError(f"native test report {path} does not exist")
    return path


def cmd_open_app(args: argparse.Namespace) -> Any:
    app = nativetest.main_bundle(Path(args.dist).absolute())
    flags = ["-W"] if args.wait else []
    SubprocessRunner().run(["/usr/bin/open", *flags, "-n", str(app)])
    return {"app": str(app)}


def cmd_native_report(args: argparse.Namespace) -> Any:
    dist = Path(args.dist)
    subject = sha256_file(Path(args.subject))
    pre: list[Check] = []
    if args.kind == "final":
        runner = SubprocessRunner()
        quarantine = runner.run(
            ["/usr/bin/xattr", "-p", "com.apple.quarantine", args.subject], check=False
        )
        pre.append(
            Check(
                "quarantine.present",
                "pass" if quarantine.returncode == 0 else "fail",
                quarantine.stdout.strip()[:60] or "no quarantine attribute",
            )
        )
        dmg_check = gatekeeper.assess(runner, Path(args.subject), kind="open")
        app_check = gatekeeper.assess(runner, nativetest.main_bundle(dist), kind="execute")
        pre.append(Check("gatekeeper.assess_dmg", dmg_check.result, dmg_check.detail))
        pre.append(Check("gatekeeper.assess_app", app_check.result, app_check.detail))
    report = nativetest.make_report(args.kind, subject, "arm64", dist, input, pre)
    validate("native-test", report, args.repo_root, label="generated report")
    atomic_write_json(Path(args.output), report)
    failed = [c["name"] for c in report["checks"] if c["result"] != "pass"]
    return {"report": args.output, "checks": len(report["checks"]), "failed": failed}


def cmd_upstream_check(args: argparse.Namespace) -> Any:
    lock = locks.load_upstream(args.repo_root)
    runner = SubprocessRunner()
    if "based_on" in lock.raw:
        if getattr(args, "open_issue", False):
            from cartes.tracking import detect

            report = detect(
                runner,
                args.repo_root,
                lock.raw["based_on"],
                os.environ.get("CARTES_GITHUB_REPO", ""),
            )
            if args.write:
                atomic_write_json(args.repo_root / "upstream-merge-proposal.json", report)
            return report
        notice = upstream.fork_proposal(runner, lock)
        if notice is None:
            return {"update": False, "upstream_version": lock.upstream_version}
        if args.write:
            atomic_write_json(args.repo_root / "upstream-merge-proposal.json", notice)
        result: dict[str, Any] = {**notice, "update": True, "written": args.write}
        if getattr(args, "open_issue", False):
            result["issue"] = upstream.open_fork_notice(
                runner, os.environ.get("CARTES_GITHUB_REPO", ""), notice
            )
        return result
    if getattr(args, "open_issue", False):
        raise CartesError("issue-based updates require a fork based_on record")
    proposal = upstream.propose(runner, lock)
    if proposal is None:
        return {"update": False, "upstream_version": lock.upstream_version}
    validate("upstream", proposal, args.repo_root, label="proposed lock")
    if args.write:
        atomic_write_json(args.repo_root / "upstream.lock.json", proposal)
    return {
        "update": True,
        "from": lock.upstream_version,
        "to": proposal["upstream_version"],
        "written": args.write,
    }


def parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="cartes")
    p.add_argument("--repo-root", type=Path, default=REPO_ROOT)
    p.add_argument("-v", "--verbose", action="store_true")
    sub = p.add_subparsers(dest="command", required=True)

    sub.add_parser("validate", help="validate locks, patches, and release records").set_defaults(
        func=cmd_validate
    )

    for stage in (
        "prepare",
        "boundary-check",
        "build",
        "test",
        "sign",
        "notarize",
        "verify",
        "publish",
        "status",
    ):
        sp = sub.add_parser(stage)
        sp.add_argument("--version", required=True)
        sp.set_defaults(func=cmd_stage, stage=stage)
        if stage == "prepare":
            sp.add_argument(
                "--provisional",
                action="store_true",
                help="unreleasable development build: skip CI and toolchain gates",
            )
        if stage in ("test", "verify"):
            sp.add_argument("--report", help="native test report from scripts/run.sh")
        if stage in ("test", "verify"):
            sp.add_argument(
                "--automated-only",
                action="store_true",
                help="vm backend: run only the automated checks (does not complete the stage)",
            )
        if stage in ("notarize", "publish"):
            sp.add_argument("--dry-run", action="store_true")
        if stage == "publish":
            sp.add_argument(
                "--notes-file", type=Path, help="reviewed Markdown for GitHub and Sparkle"
            )
        if stage == "build":
            sp.add_argument(
                "--keep-vm",
                action="store_true",
                help="keep the build VM clone for inspection (vm backend)",
            )

    vp = sub.add_parser("vm-provision", help="create the golden build VM for the locked inputs")
    vp.add_argument("--force", action="store_true", help="re-create it even if it exists")
    vp.add_argument(
        "--keep-failed", action="store_true", help="keep a failed provisioning VM for inspection"
    )
    vp.add_argument(
        "--clean", action="store_true", help="the clean test image (no developer tools) instead"
    )
    vp.set_defaults(func=cmd_vm, vm_command="vm-provision")
    sub.add_parser("vm-status", help="show Tart, golden image, and VMs").set_defaults(
        func=cmd_vm, vm_command="vm-status"
    )
    vc = sub.add_parser("vm-clean", help="delete leftover build and provisioning VMs")
    vc.add_argument("--goldens", action="store_true", help="also delete outdated golden images")
    vc.set_defaults(func=cmd_vm, vm_command="vm-clean")

    launch = sub.add_parser("open-app", help="open the candidate's main app on macOS")
    launch.add_argument("--dist", required=True, help="path to the distribution folder")
    launch.add_argument("--wait", action="store_true", help="wait for the app to quit")
    launch.set_defaults(func=cmd_open_app)

    nr = sub.add_parser("native-report", help="interactive native test (run.sh)")
    nr.add_argument("--kind", choices=("candidate", "final"), required=True)
    nr.add_argument("--dist", required=True, help="path to the distribution folder")
    nr.add_argument(
        "--subject", required=True, help="candidate-manifest.json (candidate) or the DMG (final)"
    )
    nr.add_argument("--output", required=True)
    nr.set_defaults(func=cmd_native_report)

    sub.add_parser(
        "verify-inputs", help="fetch and verify all pinned inputs (network, no execution)"
    ).set_defaults(func=cmd_verify_inputs)

    sub.add_parser(
        "check-published", help="compare published assets with committed evidence"
    ).set_defaults(func=cmd_check_published)

    uc = sub.add_parser("upstream-check")
    uc.add_argument("--write", action="store_true")
    uc.add_argument(
        "--open-issue", action="store_true", help="create an idempotent fork-review issue"
    )
    uc.set_defaults(func=cmd_upstream_check)
    return p


def main(argv: list[str] | None = None) -> int:
    args = parser().parse_args(argv)
    logging.basicConfig(
        level=logging.DEBUG if args.verbose else logging.WARNING, format="%(levelname)s %(message)s"
    )
    try:
        _emit(args.func(args))
    except CartesError as exc:
        print(f"FAILED: {exc}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        print("FAILED: interrupted; state is saved and the stage can be re-run", file=sys.stderr)
        return 130
    print(f"OK: {args.command}", file=sys.stderr)
    return 0
