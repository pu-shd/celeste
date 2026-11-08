"""Detect the native toolchain and reject combinations not listed in toolchain.lock.json."""

from __future__ import annotations

import re
from collections.abc import Callable
from dataclasses import asdict, dataclass
from pathlib import Path

from cartes.errors import ConfigError, IntegrityError
from cartes.executor import Executor, is_dir, realpath, sha256
from cartes.locks import ToolchainArch, version_matches
from cartes.runner import Runner

TOOL_PATH = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
FPC_CPU = {"arm64": "aarch64"}
CLT_DIR = "/Library/Developer/CommandLineTools"
TOOLS_LABEL = {"xcode": "Xcode", "command_line_tools": "Command Line Tools"}


@dataclass(frozen=True)
class Toolchain:
    arch: str
    macos: str
    developer_tools_kind: str  # xcode | command_line_tools
    developer_tools: str
    macos_sdk: str
    sdk_path: str
    fpc: str
    fpc_path: str
    fpc_sha256: str
    fpcdir: str

    def as_dict(self) -> dict[str, str]:
        return asdict(self)


def _developer_tools(out: Callable[[list[str]], str]) -> tuple[str, str]:
    """Return (kind, version) of the active developer directory."""
    devdir = out(["xcode-select", "-p"]).strip().rstrip("/")
    if devdir == CLT_DIR:
        info = out(["pkgutil", "--pkg-info=com.apple.pkg.CLTools_Executables"])
        match = re.search(r"^version: ([0-9][0-9.]*)$", info, re.MULTILINE)
        if not match:
            raise ConfigError(f"cannot parse Command Line Tools version: {info!r}")
        return "command_line_tools", match.group(1)
    xcode_out = out(["xcodebuild", "-version"])
    match = re.search(r"^Xcode ([0-9.]+)", xcode_out, re.MULTILINE)
    if not match:
        raise ConfigError(f"cannot parse xcodebuild -version output: {xcode_out!r}")
    return "xcode", match.group(1)


def detect(runner: Runner, ex: Executor, arch: str, fpc_path: Path | None = None) -> Toolchain:
    """Inspect the toolchain inside the build environment that ex executes in."""
    env = {"PATH": TOOL_PATH, "LC_ALL": "C"}

    def out(argv: list[str]) -> str:
        return runner.run(ex.command(argv, env)).stdout

    macos = out(["sw_vers", "-productVersion"]).strip()
    kind, tools = _developer_tools(out)
    sdk = out(["xcrun", "--sdk", "macosx", "--show-sdk-version"]).strip()
    sdk_path = out(["xcrun", "--sdk", "macosx", "--show-sdk-path"]).strip()
    if fpc_path is None:
        which = out(["/usr/bin/which", "fpc"]).strip()
        if not which:
            raise ConfigError("fpc not found on the toolchain PATH")
        fpc_path = Path(which)
    real_fpc = realpath(runner, ex, fpc_path)
    fpc_version = out([str(real_fpc), "-iV"]).strip()
    cpu = out([str(real_fpc), f"-P{FPC_CPU[arch]}", "-iTP"]).strip()
    if cpu != FPC_CPU[arch]:
        raise ConfigError(f"fpc cannot target {FPC_CPU[arch]} (reported {cpu!r})")
    # Homebrew and the official installer keep units in <prefix>/lib/fpc/<version>.
    fpcdir = real_fpc.parent.parent / "lib" / "fpc" / fpc_version
    if not is_dir(runner, ex, fpcdir / "units" / f"{FPC_CPU[arch]}-darwin"):
        raise ConfigError(f"FPC units for {FPC_CPU[arch]}-darwin not found under {fpcdir}")
    return Toolchain(
        arch=arch,
        macos=macos,
        developer_tools_kind=kind,
        developer_tools=tools,
        macos_sdk=sdk,
        sdk_path=sdk_path,
        fpc=fpc_version,
        fpc_path=str(real_fpc),
        fpc_sha256=sha256(runner, ex, real_fpc),
        fpcdir=str(fpcdir),
    )


def check_supported(tc: Toolchain, lock: ToolchainArch) -> None:
    problems = []
    if tc.fpc != lock.fpc_version:
        problems.append(f"fpc {tc.fpc} (locked {lock.fpc_version})")
    accepted = lock.developer_tools.get(tc.developer_tools_kind, ())
    if not version_matches(tc.developer_tools, accepted):
        problems.append(
            f"{TOOLS_LABEL.get(tc.developer_tools_kind, tc.developer_tools_kind)} "
            f"{tc.developer_tools} (supported {', '.join(accepted) or 'none'})"
        )
    if not version_matches(tc.macos_sdk, lock.macos_sdk):
        problems.append(f"macOS SDK {tc.macos_sdk} (supported {', '.join(lock.macos_sdk)})")
    if not version_matches(tc.macos, lock.build_macos):
        problems.append(f"build macOS {tc.macos} (supported {', '.join(lock.build_macos)})")
    if problems:
        raise IntegrityError("unsupported toolchain: " + "; ".join(problems))
