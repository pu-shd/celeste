"""Configuration from environment variables, validated at startup.

Each stage asks only for the settings it needs, so the build stage never sees signing or
publication settings. Values are validated against strict patterns; nothing here is ever
interpreted by a shell.
"""

from __future__ import annotations

import re
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path

from cartes.errors import ConfigError

VERSION_RE = re.compile(r"^(?P<upstream>[0-9]+\.[0-9]+-[0-9]+)-c(?P<n>[0-9]+)$")
PRODUCT_VERSION_RE = re.compile(
    r"(?P<base>[1-9][0-9]{0,3}\.(?:0|[1-9][0-9]?)\.(?:0|[1-9][0-9]?))(?:-rc\.(?P<n>[1-9][0-9]{0,2}))?"
)
MAX_PRODUCT_RC = 255
ARCH = "arm64"  # Apple Silicon only
# Celeste's settings version: cdcver in skychart/cdc_version.inc. Every profile the
# release tests seed carries it. With an older one Celeste treats the run as an upgrade
# and holds startup on its modal Release Notes window, so no chart is ever drawn. The
# prepare stage stops when the source's cdcver differs (see branding.check_config_version).
PROFILE_CONFIG_VERSION = "4.3u"

_PATTERNS: dict[str, tuple[str, str]] = {
    "CARTES_BUILD_BACKEND": (r"^(vm|user)$", "vm (disposable macOS VM) or user (build account)"),
    "CARTES_VM_CPUS": (r"^[0-9]{1,3}$", "a number of virtual CPUs"),
    "CARTES_VM_MEMORY_GB": (r"^[0-9]{1,4}$", "guest memory in GB"),
    "CARTES_BUILD_USER": (r"^_?[a-z][a-z0-9_]{1,30}$", "a local macOS account short name"),
    "CARTES_SIGN_IDENTITY": (r"^[0-9A-F]{40}$", "the 40-hex SHA-1 fingerprint of the certificate"),
    "CARTES_TEAM_ID": (r"^[A-Z0-9]{10}$", "a 10-character Apple Team ID"),
    "CARTES_NOTARY_PROFILE": (r"^[A-Za-z0-9._-]{1,64}$", "a notarytool keychain profile name"),
    "CARTES_GITHUB_REPO": (r"^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", "owner/name"),
    "CARTES_REQUIRED_CHECKS": (r"^[A-Za-z0-9 _./()-]+(,[A-Za-z0-9 _./()-]+)*$", "comma list"),
}
_PATH_VARS = ("CARTES_BUILD_ROOT", "CARTES_SIGN_ROOT", "CARTES_STATE_ROOT", "CARTES_VM_ROOT")


def _get(env: Mapping[str, str], name: str) -> str:
    value = env.get(name, "")
    if not value:
        raise ConfigError(f"required environment variable {name} is not set")
    if name in _PATTERNS:
        pattern, desc = _PATTERNS[name]
        if not re.fullmatch(pattern, value):
            raise ConfigError(f"{name} is invalid; expected {desc}")
    return value


def _path(env: Mapping[str, str], name: str) -> Path:
    value = _get(env, name)
    path = Path(value)
    if not path.is_absolute():
        raise ConfigError(f"{name} must be an absolute path")
    if any(part == ".." for part in path.parts):
        raise ConfigError(f"{name} must not contain '..'")
    return path


def product_version_order(version: str) -> tuple[int, int, int, int] | None:
    match = PRODUCT_VERSION_RE.fullmatch(version)
    if match is None:
        return None
    candidate = match["n"]
    if candidate is not None and int(candidate) > MAX_PRODUCT_RC:
        return None
    major, minor, patch = (int(part) for part in match["base"].split("."))
    # Within a product version the final release follows all permitted candidates.
    return major, minor, patch, int(candidate) if candidate is not None else MAX_PRODUCT_RC + 1


def parse_version(version: str) -> tuple[str, int]:
    product = PRODUCT_VERSION_RE.fullmatch(version)
    if product is not None and int(product["n"] or "0") <= MAX_PRODUCT_RC:
        return product["base"], int(product["n"] or "0")
    match = VERSION_RE.fullmatch(version)
    if not match:
        raise ConfigError(
            f"release version {version!r} is invalid; expected X.Y.Z, X.Y.Z-rc.N "
            "(N=1..255) or historical <upstream>-c<N>"
        )
    return match["upstream"], int(match["n"])


@dataclass(frozen=True)
class CommonConfig:
    arch: str
    state_root: Path


@dataclass(frozen=True)
class BuildConfig:
    build_user: str
    build_root: Path


@dataclass(frozen=True)
class VMConfig:
    root: Path  # Tart home, golden image metadata, caches, VM-only SSH key
    build_root: Path  # host directory that receives candidates from the VM
    cpus: int
    memory_gb: int


@dataclass(frozen=True)
class SignConfig:
    sign_root: Path
    identity: str
    team_id: str


@dataclass(frozen=True)
class NotaryConfig:
    profile: str


@dataclass(frozen=True)
class PublishConfig:
    repo: str
    required_checks: tuple[str, ...]


def common(env: Mapping[str, str]) -> CommonConfig:
    return CommonConfig(arch=ARCH, state_root=_path(env, "CARTES_STATE_ROOT"))


def build(env: Mapping[str, str]) -> BuildConfig:
    return BuildConfig(
        build_user=_get(env, "CARTES_BUILD_USER"), build_root=_path(env, "CARTES_BUILD_ROOT")
    )


def backend(env: Mapping[str, str]) -> str:
    return _get(env, "CARTES_BUILD_BACKEND")


def _int(env: Mapping[str, str], name: str, low: int, high: int) -> int:
    value = int(_get(env, name))
    if not low <= value <= high:
        raise ConfigError(f"{name} must be between {low} and {high}")
    return value


def vm(env: Mapping[str, str]) -> VMConfig:
    return VMConfig(
        root=_path(env, "CARTES_VM_ROOT"),
        build_root=_path(env, "CARTES_BUILD_ROOT"),
        cpus=_int(env, "CARTES_VM_CPUS", 2, 64),
        memory_gb=_int(env, "CARTES_VM_MEMORY_GB", 8, 512),
    )


def sign(env: Mapping[str, str]) -> SignConfig:
    return SignConfig(
        sign_root=_path(env, "CARTES_SIGN_ROOT"),
        identity=_get(env, "CARTES_SIGN_IDENTITY"),
        team_id=_get(env, "CARTES_TEAM_ID"),
    )


def notary(env: Mapping[str, str]) -> NotaryConfig:
    return NotaryConfig(profile=_get(env, "CARTES_NOTARY_PROFILE"))


def publish(env: Mapping[str, str]) -> PublishConfig:
    checks = tuple(c.strip() for c in _get(env, "CARTES_REQUIRED_CHECKS").split(","))
    return PublishConfig(repo=_get(env, "CARTES_GITHUB_REPO"), required_checks=checks)


def sign_root(env: Mapping[str, str]) -> Path:
    return _path(env, "CARTES_SIGN_ROOT")


def check_root_separation(
    build_root: Path, sign_root_: Path, state_root: Path, vm_root: Path | None = None
) -> None:
    roots = {"CARTES_BUILD_ROOT": build_root, "CARTES_SIGN_ROOT": sign_root_}
    if vm_root is not None:
        roots["CARTES_VM_ROOT"] = vm_root
    for name, root in roots.items():
        for other_name, other in {**roots, "CARTES_STATE_ROOT": state_root}.items():
            if name != other_name and (
                root == other or other in root.parents or root in other.parents
            ):
                raise ConfigError(f"{name} and {other_name} must not overlap")
