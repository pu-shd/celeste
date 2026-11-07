"""Detect the native toolchain and reject combinations not listed in toolchain.lock.json."""

from __future__ import annotations

import re
from dataclasses import asdict, dataclass
from pathlib import Path

from cartes.errors import ConfigError, IntegrityError
from cartes.fsutil import sha256_file
from cartes.locks import ToolchainArch, version_matches
from cartes.runner import Runner

TOOL_PATH = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
FPC_CPU = {"arm64": "aarch64"}


@dataclass(frozen=True)
class Toolchain:
    arch: str
    macos: str
    xcode: str
    macos_sdk: str
    sdk_path: str
    fpc: str
    fpc_path: str
    fpc_sha256: str
    fpcdir: str

    def as_dict(self) -> dict[str, str]:
        return asdict(self)


def detect(runner: Runner, arch: str, fpc_path: Path | None = None) -> Toolchain:
    env = {"PATH": TOOL_PATH, "LC_ALL": "C"}
    macos = runner.run(["sw_vers", "-productVersion"], env=env).stdout.strip()
    xcode_out = runner.run(["xcodebuild", "-version"], env=env).stdout
    match = re.search(r"^Xcode ([0-9.]+)", xcode_out, re.MULTILINE)
    if not match:
        raise ConfigError(f"cannot parse xcodebuild -version output: {xcode_out!r}")
    xcode = match.group(1)
    sdk = runner.run(["xcrun", "--sdk", "macosx", "--show-sdk-version"], env=env).stdout.strip()
    sdk_path = runner.run(["xcrun", "--sdk", "macosx", "--show-sdk-path"], env=env).stdout.strip()
    if fpc_path is None:
        which = runner.run(["/usr/bin/which", "fpc"], env=env).stdout.strip()
        if not which:
            raise ConfigError("fpc not found on the toolchain PATH")
        fpc_path = Path(which)
    real_fpc = fpc_path.resolve()
    fpc_version = runner.run([str(real_fpc), "-iV"], env=env).stdout.strip()
    cpu = runner.run([str(real_fpc), f"-P{FPC_CPU[arch]}", "-iTP"], env=env).stdout.strip()
    if cpu != FPC_CPU[arch]:
        raise ConfigError(f"fpc cannot target {FPC_CPU[arch]} (reported {cpu!r})")
    # Homebrew and the official installer keep units in <prefix>/lib/fpc/<version>.
    fpcdir = real_fpc.parent.parent / "lib" / "fpc" / fpc_version
    if not (fpcdir / "units" / f"{FPC_CPU[arch]}-darwin").is_dir():
        raise ConfigError(f"FPC units for {FPC_CPU[arch]}-darwin not found under {fpcdir}")
    return Toolchain(
        arch=arch,
        macos=macos,
        xcode=xcode,
        macos_sdk=sdk,
        sdk_path=sdk_path,
        fpc=fpc_version,
        fpc_path=str(real_fpc),
        fpc_sha256=sha256_file(real_fpc),
        fpcdir=str(fpcdir),
    )


def check_supported(tc: Toolchain, lock: ToolchainArch) -> None:
    problems = []
    if tc.fpc != lock.fpc_version:
        problems.append(f"fpc {tc.fpc} (locked {lock.fpc_version})")
    if not version_matches(tc.xcode, lock.xcode):
        problems.append(f"Xcode {tc.xcode} (supported {', '.join(lock.xcode)})")
    if not version_matches(tc.macos_sdk, lock.macos_sdk):
        problems.append(f"macOS SDK {tc.macos_sdk} (supported {', '.join(lock.macos_sdk)})")
    if not version_matches(tc.macos, lock.build_macos):
        problems.append(f"build macOS {tc.macos} (supported {', '.join(lock.build_macos)})")
    if problems:
        raise IntegrityError("unsupported toolchain: " + "; ".join(problems))
