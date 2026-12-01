"""Native build in an isolated build environment, and candidate transfer.

The operator process only orchestrates: every command that executes upstream or Lazarus
build code runs through an Executor (cartes.executor), which is either the unprivileged
build account or a disposable virtual machine (cartes.vm). After the build, the staged
distribution is copied into the operator-owned signing workspace; all later stages work
on that copy and never invoke upstream build code.
"""

from __future__ import annotations

import plistlib
import re
import shutil
from dataclasses import dataclass
from pathlib import Path

from cartes import branding, config
from cartes.errors import CartesError, ConfigError, IntegrityError
from cartes.executor import Executor, is_dir, read_text, sha256
from cartes.locks import ToolchainArch, UpstreamLock
from cartes.runner import Runner
from cartes.toolchain import FPC_CPU, TOOL_PATH, Toolchain

DIST_DIR_NAME = "Cartes du Ciel"
# Upstream buildpkg_macarm.sh options: smartlinking, strip, 8 MiB stack.
UPSTREAM_FPCOPTS = "-CX -XX -Xs -Cs8388608 -Xm"
INSTALL_TARGETS = ("install", "install_data", "install_doc")
# SkyChart's Makefile links against the cocoa LCL and these Lazarus packages, and runs
# tools/svn2revisioninc; "lazbuild" alone builds only the nogui LCL.
LAZARUS_TARGETS = ("lazbuild", "lcl", "basecomponents", "bigidecomponents", "tools")
LAZARUS_REQUIRED = (
    "lcl/units/{cpu}-darwin/cocoa/interfaces.ppu",
    "packager/units/{cpu}-darwin",
    "components/lazutils/lib/{cpu}-darwin",
    "components/freetype/lib/{cpu}-darwin",
    "components/lazcontrols/lib/{cpu}-darwin/cocoa",
    "components/synedit/units/{cpu}-darwin/cocoa",
    "components/turbopower_ipro/units/{cpu}-darwin/cocoa",
    "components/printers/lib/{cpu}-darwin/cocoa",
    "components/cairocanvas/lib/{cpu}-darwin/cocoa",
    "components/PascalScript/Source/lib/{cpu}-darwin",
    "components/ideintf/units/{cpu}-darwin/cocoa",
    "tools/svn2revisioninc",
)


@dataclass(frozen=True)
class BuildPaths:
    """Paths inside the build environment (the build account's or the VM's filesystem)."""

    root: Path  # <build root>/<version>/<arch>
    home: Path  # HOME for build commands
    toolchain_root: Path  # <build root>/toolchain

    @property
    def src(self) -> Path:
        return self.root / "src"

    @property
    def prefix(self) -> Path:
        # No spaces: upstream install_darwin.sh uses $destdir unquoted. The folder is
        # renamed to DIST_DIR_NAME when the candidate is transferred.
        return self.root / "stage" / "skychart"

    def lazarus(self, commit: str) -> Path:
        return self.toolchain_root / f"lazarus-{commit}"


def build_paths(build_root: Path, version: str, arch: str) -> BuildPaths:
    return BuildPaths(build_root / version / arch, build_root / "home", build_root / "toolchain")


def tool_path(tc: Toolchain) -> str:
    """PATH for build commands: the compiler's own bin directory first, so makefiles find
    fpcres, fpcmake and the other FPC tools of the same installation."""
    return f"{Path(tc.fpc_path).parent}:{TOOL_PATH}"


def lazarus_marker(lock: ToolchainArch, tc: Toolchain) -> str:
    return f"{lock.lazarus_commit} {tc.fpc_sha256} {','.join(LAZARUS_TARGETS)}"


def build_lazarus(
    runner: Runner,
    ex: Executor,
    lazdir: Path,
    lock: ToolchainArch,
    lazarus_snapshot: Path,
    tc: Toolchain,
    log: Path,
) -> Path:
    """Extract the pinned Lazarus snapshot and build lazbuild + LCL (cocoa) once per input."""
    marker = lazdir / ".cartes-built"
    found = read_text(runner, ex, marker)
    if found is not None and found.strip() == lazarus_marker(lock, tc):
        return lazdir
    cpu = FPC_CPU[lock.arch]
    runner.run(ex.command(["/bin/rm", "-rf", str(lazdir)]))
    runner.run(ex.command(["/bin/mkdir", "-p", str(lazdir)]))
    runner.run(
        ex.command(
            [
                "/usr/bin/tar",
                "-xzf",
                str(lazarus_snapshot),
                "--strip-components",
                "1",
                "-C",
                str(lazdir),
            ]
        )
    )
    runner.run(
        ex.command(
            [
                "/usr/bin/make",
                "-C",
                str(lazdir),
                *LAZARUS_TARGETS,
                "LCL_PLATFORM=cocoa",
                f"CPU_TARGET={cpu}",
                f"FPC={tc.fpc_path}",
            ],
            {"SDKROOT": tc.sdk_path, "FPCDIR": tc.fpcdir, "PATH": tool_path(tc)},
        ),
        stdout_path=log,
    )
    missing = [
        rel
        for rel in (r.format(cpu=cpu) for r in LAZARUS_REQUIRED)
        if runner.run(ex.command(["/bin/test", "-e", str(lazdir / rel)]), check=False).returncode
    ]
    if missing:
        raise IntegrityError(f"Lazarus build is missing units SkyChart needs: {missing}")
    runner.run(
        ex.command(
            [
                "/bin/sh",
                "-c",
                'printf "%s\\n" "$1" > "$2"',
                "sh",
                lazarus_marker(lock, tc),
                str(marker),
            ]
        )
    )
    return lazdir


def revision_include(original: str, version: str, commit: str) -> str:
    """Stamp an archived source tree without relying on a missing .git directory."""
    try:
        config.parse_version(version)
    except ConfigError as error:
        raise IntegrityError("invalid build revision identity") from error
    if not re.fullmatch(r"[a-f0-9]{40}", commit):
        raise IntegrityError("invalid build revision identity")
    revision = (
        version.split("-", 1)[1] + " g" if config.VERSION_RE.fullmatch(version) else "g"
    ) + commit[:12]
    result, count = re.subn(
        r"(?m)^const RevisionStr = '[^'\n]*';$", "const RevisionStr = '" + revision + "';", original
    )
    if count != 1:
        raise IntegrityError("source must contain exactly one revision declaration")
    return result


def build_skychart(
    runner: Runner,
    ex: Executor,
    paths: BuildPaths,
    lock: UpstreamLock,
    tc_lock: ToolchainArch,
    build_input: Path,
    lazdir: Path,
    tc: Toolchain,
    log: Path,
) -> Path:
    cpu = FPC_CPU[tc_lock.arch]
    env = {
        "PATH": tool_path(tc),
        "SDKROOT": tc.sdk_path,
        "FPCDIR": tc.fpcdir,
        "CPU_TARGET": cpu,
        "MACOSX_DEPLOYMENT_TARGET": tc_lock.min_macos,
    }
    runner.run(ex.command(["/bin/rm", "-rf", str(paths.root)]))
    runner.run(ex.command(["/bin/mkdir", "-p", str(paths.src), str(paths.prefix.parent)]))
    runner.run(
        ex.command(
            [
                "/usr/bin/tar",
                "-xf",
                str(build_input),
                "--strip-components",
                "1",
                "-C",
                str(paths.src),
            ]
        )
    )
    revision_path = paths.src / "skychart" / "revision.inc"
    original_revision = read_text(runner, ex, revision_path)
    if original_revision is None:
        raise IntegrityError("missing source revision.inc")
    revision = revision_include(
        original_revision, paths.root.parent.name, lock.source("skychart").commit
    )
    # Guest.command deliberately gives SSH -n: pass text as an argv value, never stdin.
    writer = (
        "from pathlib import Path; import sys; "
        "path = Path(sys.argv[1]); text = sys.argv[2]; path.write_text(text); "
        "assert path.read_text() == text; print('PASS: stamped archived-source build revision')"
    )
    runner.run(
        ex.command(["/usr/bin/python3", "-c", writer, str(revision_path), revision]),
        stdout_path=log,
    )
    # Bootstrap stdlib metadata tooling before any fetched-source configuration,
    # including native dependencies. Nothing is installed into system Python.
    runner.run(
        ex.command(
            [
                "/bin/sh",
                "-c",
                'cd "$1" && shift && exec "$@"',
                "sh",
                str(paths.src),
                "/usr/bin/python3",
                "-m",
                "venv",
                "--without-pip",
                ".venv",
            ],
            env,
        ),
        stdout_path=log,
    )
    from cartes.native import build_openssl, openssl_source

    native_source = openssl_source(lock)
    native_libdir: Path | None = None
    if native_source is not None:
        source_dir = paths.src / "native-sources" / "openssl" / f"openssl-{native_source.version}"
        libdir = build_openssl(runner, ex, source_dir, paths.root / "native" / "openssl", env, log)
        native_libdir = libdir
        env["NAVCELESTE_OPENSSL_LIBDIR"] = str(libdir)
    from cartes.xplanet import build_xplanet, source_inputs

    renderer_libdir: Path | None = None
    if source_inputs(lock):
        renderer_libdir = build_xplanet(
            runner,
            ex,
            paths.src,
            paths.root / "native" / "xplanet",
            paths.prefix.parent / "native-tests",
            env,
            log,
        )
        env["NAVCELESTE_XPLANET_LIBDIR"] = str(renderer_libdir)
    fpcbin = str(Path(tc.fpc_path).parent)
    steps: list[tuple[list[str], dict[str, str]]] = [
        (
            [
                "/bin/bash",
                "./configure",
                f"fpcbin={fpcbin}",
                f"fpc={tc.fpcdir}",
                f"lazarus={lazdir}",
                f"prefix={paths.prefix}",
                f"target={cpu}-darwin",
            ],
            env,
        ),
        (["/usr/bin/make", f"CPU_TARGET={cpu}", "clean"], env),
        (["/usr/bin/make", f"CPU_TARGET={cpu}"], {**env, "fpcopts": UPSTREAM_FPCOPTS}),
    ]
    for target in INSTALL_TARGETS:
        if target in lock.excluded_targets:
            raise IntegrityError(f"install target {target} is both required and excluded")
        steps.append((["/usr/bin/make", target, f"CPU_TARGET={cpu}"], env))
    for argv, step_env in steps:
        # macOS /usr/bin/env has no -C; a fixed sh snippet changes directory, with every
        # value passed as a positional argument rather than interpolated into the script.
        runner.run(
            ex.command(
                ["/bin/sh", "-c", 'cd "$1" && shift && exec "$@"', "sh", str(paths.src), *argv],
                step_env,
            ),
            stdout_path=log,
        )
    if lock.licenses_approved:
        runner.run(
            ex.command(
                [
                    "/bin/sh",
                    "-c",
                    'cd "$1" && shift && exec "$@"',
                    "sh",
                    str(paths.src),
                    ".venv/bin/python",
                    "-m",
                    "tools.compliance.data_provenance",
                    "--installed",
                    str(paths.prefix),
                    "--require-approved",
                ],
                env,
            ),
            stdout_path=log,
        )
    if not is_dir(runner, ex, paths.prefix / "skychart.app"):
        raise CartesError(f"build finished but {paths.prefix}/skychart.app was not produced")
    # Catgen is compiled by the source build but not installed by upstream Darwin packaging.
    runner.run(
        ex.command(["/bin/cp", str(paths.src / "skychart/catgen"), str(paths.prefix / "catgen")]),
        stdout_path=log,
    )
    if native_libdir is not None:
        for name in ("libcrypto.3.dylib", "libssl.3.dylib"):
            expected_hash = sha256(runner, ex, native_libdir / name)
            installed_hash = sha256(
                runner, ex, paths.prefix / "skychart.app/Contents/Frameworks" / name
            )
            if expected_hash != installed_hash:
                raise IntegrityError(f"installed OpenSSL differs from the source build: {name}")
            with log.open("a") as stream:
                stream.write(f"PASS: installed source-built {name} SHA256={installed_hash}\n")
    if renderer_libdir is not None:
        for name in ("xplanet", "libjpeg.9.dylib", "libpng16.16.dylib"):
            expected_hash = sha256(runner, ex, renderer_libdir / name)
            installed_hash = sha256(runner, ex, paths.prefix / "data/planet" / name)
            if expected_hash != installed_hash:
                raise IntegrityError(f"installed renderer differs from the source build: {name}")
            with log.open("a") as stream:
                stream.write(f"PASS: installed source-built {name} SHA256={installed_hash}\n")
    return paths.prefix


def seal_tree(root: Path) -> None:
    """Remove write permission everywhere, so nothing (Finder's .DS_Store included) can
    change the candidate after its manifest is recorded without the tooling noticing."""
    for path in [root, *root.rglob("*")]:
        if not path.is_symlink():
            path.chmod(path.stat().st_mode & ~0o222)


def unseal_tree(root: Path) -> None:
    """Give the owner write access again (for a working copy that will be signed)."""
    for path in [root, *root.rglob("*")]:
        if not path.is_symlink():
            path.chmod(path.stat().st_mode | 0o200)


def remove_tree(root: Path) -> None:
    """shutil.rmtree that also removes sealed trees."""
    if not root.exists() and not root.is_symlink():
        return
    if root.is_dir() and not root.is_symlink():
        for path in [root, *root.rglob("*")]:
            if path.is_dir() and not path.is_symlink():
                path.chmod(path.stat().st_mode | 0o700)
        shutil.rmtree(root)
    else:
        root.unlink()


def transfer_candidate(staged: Path, dest: Path) -> Path:
    """Copy the staged distribution into the operator-owned signing workspace."""
    if dest.exists():
        remove_tree(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copytree(staged, dest, symlinks=True)
    for path in [dest, *dest.rglob("*")]:
        if path.is_symlink():
            continue
        mode = path.stat().st_mode
        # Readable (so the build account can run native tests) but writable only by us.
        path.chmod((mode | 0o444 | (0o111 if path.is_dir() else 0)) & ~0o022)
    return dest


def set_bundle_versions(
    dist: Path, upstream_version: str, *, identity: branding.Identity | None = None
) -> list[str]:
    """Replace the upstream 1.0 placeholder versions, as upstream packaging does."""
    short, _, rev = upstream_version.partition("-")
    changed = []
    for plist_path in sorted(dist.glob("*.app/Contents/Info.plist")):
        with plist_path.open("rb") as fh:
            info = plistlib.load(fh)
        info["CFBundleShortVersionString"] = (
            identity.constants["ProductShortVersion"] if identity and identity.version else short
        )
        info["CFBundleVersion"] = (
            identity.constants["ProductBundleVersion"] if identity and identity.version else rev
        )
        with plist_path.open("wb") as fh:
            plistlib.dump(info, fh)
        changed.append(plist_path.relative_to(dist).as_posix())
    if not changed:
        raise IntegrityError(f"no application bundles found in {dist}")
    return changed


def collect_link_maps(runner: Runner, ex: Executor, paths: BuildPaths) -> Path:
    """Export maps separately from the installed app, before the VM is destroyed."""
    from cartes.linkmap import REQUIRED

    output = runner.run(
        ex.command(["/usr/bin/find", str(paths.src), "-type", "f", "-name", "*.map", "-print"])
    ).stdout
    maps = [Path(line) for line in output.splitlines() if line]
    if any(not p.is_relative_to(paths.src) or p.suffix != ".map" for p in maps):
        raise IntegrityError("link map discovery returned an unexpected path")
    if not maps or len(set(maps)) != len(maps):
        raise IntegrityError("missing or duplicate link maps in build output")
    for name in REQUIRED:
        if sum(p.name == name for p in maps) != 1:
            raise IntegrityError(f"required link maps missing or ambiguous: {name}")
    destination = paths.prefix.parent / "linkmaps"
    runner.run(ex.command(["/bin/mkdir", "-p", str(destination)]))
    for path in maps:
        target = destination / path.relative_to(paths.src)
        runner.run(ex.command(["/bin/mkdir", "-p", str(target.parent)]))
        runner.run(ex.command(["/bin/cp", str(path), str(target)]))
    return destination
