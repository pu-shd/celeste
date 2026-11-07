"""Native build as the unprivileged build account, and candidate transfer.

The operator process only orchestrates: every command that executes upstream or Lazarus
build code runs through boundary.as_build_user. After the build, the operator copies the
staged distribution into the operator-owned signing workspace; all later stages work on
that copy and never invoke upstream build code.
"""

from __future__ import annotations

import plistlib
import shutil
from dataclasses import dataclass
from pathlib import Path

from cartes.boundary import as_build_user
from cartes.errors import CartesError, IntegrityError
from cartes.locks import ToolchainArch, UpstreamLock
from cartes.runner import Runner
from cartes.toolchain import FPC_CPU, Toolchain

DIST_DIR_NAME = "Cartes du Ciel"
# Upstream buildpkg_macarm.sh options: smartlinking, strip, 8 MiB stack.
UPSTREAM_FPCOPTS = "-CX -XX -Xs -Cs8388608"
INSTALL_TARGETS = ("install", "install_data", "install_doc")


@dataclass(frozen=True)
class BuildPaths:
    root: Path  # CARTES_BUILD_ROOT/<version>/<arch>, owned by the build user
    home: Path  # HOME for the build user during builds
    toolchain_root: Path  # CARTES_BUILD_ROOT/toolchain

    @property
    def src(self) -> Path:
        return self.root / "src"

    @property
    def prefix(self) -> Path:
        return self.root / "stage" / DIST_DIR_NAME

    def lazarus(self, commit: str) -> Path:
        return self.toolchain_root / f"lazarus-{commit}"


def build_paths(build_root: Path, version: str, arch: str) -> BuildPaths:
    return BuildPaths(build_root / version / arch, build_root / "home", build_root / "toolchain")


def _as(
    user: str, paths: BuildPaths, argv: list[str], extra: dict[str, str] | None = None
) -> list[str]:
    return as_build_user(user, paths.home, argv, extra)


def build_lazarus(
    runner: Runner,
    user: str,
    paths: BuildPaths,
    lock: ToolchainArch,
    lazarus_snapshot: Path,
    tc: Toolchain,
    log: Path,
) -> Path:
    """Extract the pinned Lazarus snapshot and build lazbuild + LCL (cocoa) once per commit."""
    lazdir = paths.lazarus(lock.lazarus_commit)
    marker = lazdir / ".cartes-built"
    if marker.is_file() and marker.read_text().strip() == f"{lock.lazarus_commit} {tc.fpc_sha256}":
        return lazdir
    cpu = FPC_CPU[lock.arch]
    runner.run(_as(user, paths, ["/bin/rm", "-rf", str(lazdir)]))
    runner.run(_as(user, paths, ["/bin/mkdir", "-p", str(lazdir)]))
    runner.run(
        _as(
            user,
            paths,
            [
                "/usr/bin/tar",
                "-xzf",
                str(lazarus_snapshot),
                "--strip-components",
                "1",
                "-C",
                str(lazdir),
            ],
        )
    )
    runner.run(
        _as(
            user,
            paths,
            [
                "/usr/bin/make",
                "-C",
                str(lazdir),
                "lazbuild",
                "LCL_PLATFORM=cocoa",
                f"CPU_TARGET={cpu}",
                f"FPC={tc.fpc_path}",
            ],
            {"SDKROOT": tc.sdk_path, "FPCDIR": tc.fpcdir},
        ),
        stdout_path=log,
    )
    runner.run(
        _as(
            user,
            paths,
            [
                "/bin/sh",
                "-c",
                'printf "%s\\n" "$1" > "$2"',
                "sh",
                f"{lock.lazarus_commit} {tc.fpc_sha256}",
                str(marker),
            ],
        )
    )
    return lazdir


def build_skychart(
    runner: Runner,
    user: str,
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
        "SDKROOT": tc.sdk_path,
        "FPCDIR": tc.fpcdir,
        "CPU_TARGET": cpu,
        "MACOSX_DEPLOYMENT_TARGET": tc_lock.min_macos,
    }
    runner.run(_as(user, paths, ["/bin/rm", "-rf", str(paths.root)]))
    runner.run(_as(user, paths, ["/bin/mkdir", "-p", str(paths.src), str(paths.prefix.parent)]))
    runner.run(
        _as(
            user,
            paths,
            [
                "/usr/bin/tar",
                "-xf",
                str(build_input),
                "--strip-components",
                "1",
                "-C",
                str(paths.src),
            ],
        )
    )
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
            _as(
                user,
                paths,
                ["/bin/sh", "-c", 'cd "$1" && shift && exec "$@"', "sh", str(paths.src), *argv],
                step_env,
            ),
            stdout_path=log,
        )
    if not (paths.prefix / "skychart.app").is_dir():
        raise CartesError(f"build finished but {paths.prefix}/skychart.app was not produced")
    return paths.prefix


def transfer_candidate(staged: Path, dest: Path) -> Path:
    """Copy the staged distribution into the operator-owned signing workspace."""
    if dest.exists():
        shutil.rmtree(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copytree(staged, dest, symlinks=True)
    for path in [dest, *dest.rglob("*")]:
        if path.is_symlink():
            continue
        mode = path.stat().st_mode
        # Readable (so the build account can run native tests) but writable only by us.
        path.chmod((mode | 0o444 | (0o111 if path.is_dir() else 0)) & ~0o022)
    return dest


def set_bundle_versions(dist: Path, upstream_version: str) -> list[str]:
    """Replace the upstream 1.0 placeholder versions, as upstream packaging does."""
    short, _, rev = upstream_version.partition("-")
    changed = []
    for plist_path in sorted(dist.glob("*.app/Contents/Info.plist")):
        with plist_path.open("rb") as fh:
            info = plistlib.load(fh)
        info["CFBundleShortVersionString"] = short
        info["CFBundleVersion"] = rev
        with plist_path.open("wb") as fh:
            plistlib.dump(info, fh)
        changed.append(plist_path.relative_to(dist).as_posix())
    if not changed:
        raise IntegrityError(f"no application bundles found in {dist}")
    return changed
