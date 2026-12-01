"""Typed access to upstream.lock.json and toolchain.lock.json."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Any

from cartes.errors import ConfigError
from cartes.schemas import load_validated


@dataclass(frozen=True)
class GitSource:
    name: str
    url: str
    ref: str
    commit: str
    license_files: tuple[str, ...]


@dataclass(frozen=True)
class Archive:
    name: str
    url: str
    version: str
    sha256: str
    extract_to: str
    format: str = "archive"
    recipe: str = ""
    recipe_sha256: str = ""


@dataclass(frozen=True)
class Patch:
    file: str
    sha256: str
    applies_to: str


@dataclass(frozen=True)
class VendoredBinary:
    source: str
    path: str
    sha256: str
    arch: str


@dataclass(frozen=True)
class UpstreamLock:
    upstream_version: str
    sources: tuple[GitSource, ...]
    archives: tuple[Archive, ...]
    patches: tuple[Patch, ...]
    vendored: tuple[VendoredBinary, ...]
    excluded_targets: tuple[str, ...]
    raw: dict[str, Any]

    @property
    def licenses_approved(self) -> bool:
        review = self.raw.get("license_review", [])
        return bool(review) and all(item["status"] == "approved" for item in review)

    def source(self, name: str) -> GitSource:
        for src in self.sources:
            if src.name == name:
                return src
        raise ConfigError(f"upstream.lock.json has no source named {name!r}")


@dataclass(frozen=True)
class VMSpec:
    tart_version: str
    tart_url: str
    tart_sha256: str
    tart_team_id: str
    ipsw_url: str
    ipsw_sha1: str
    ipsw_version: str
    ipsw_build: str
    homebrew_version: str
    homebrew_url: str
    homebrew_sha256: str
    disk_gb: int


@dataclass(frozen=True)
class ToolchainArch:
    arch: str
    fpc_target: str
    fpc_version: str
    lazarus_url: str
    lazarus_commit: str
    lazarus_version: str
    developer_tools: dict[str, tuple[str, ...]]
    macos_sdk: tuple[str, ...]
    build_macos: tuple[str, ...]
    min_macos: str
    vm: VMSpec | None = None
    fpc_url: str | None = None
    fpc_ref: str | None = None
    fpc_commit: str | None = None
    fpc_license_files: tuple[str, ...] = ()
    native_build_revision: str = ""

    @property
    def lazarus_ref(self) -> str:
        return f"refs/tags/lazarus_{self.lazarus_version.replace('.', '_')}"

    def fpc_source(self) -> GitSource | None:
        """The compiler source when FPC is built from source (VM backend)."""
        if not (self.fpc_url and self.fpc_ref and self.fpc_commit):
            return None
        return GitSource("fpc", self.fpc_url, self.fpc_ref, self.fpc_commit, self.fpc_license_files)

    def lazarus_source(self) -> GitSource:
        return GitSource(
            "lazarus", self.lazarus_url, self.lazarus_ref, self.lazarus_commit, ("COPYING.txt",)
        )


@dataclass(frozen=True)
class ToolchainLock:
    status: str
    architectures: dict[str, ToolchainArch]

    def for_arch(self, arch: str) -> ToolchainArch:
        if arch not in self.architectures:
            raise ConfigError(f"toolchain.lock.json does not support architecture {arch!r}")
        return self.architectures[arch]


def load_upstream(repo_root: Path) -> UpstreamLock:
    raw = load_validated("upstream", repo_root / "upstream.lock.json", repo_root)
    sources = tuple(
        GitSource(s["name"], s["url"], s["ref"], s["commit"], tuple(s["license_files"]))
        for s in raw["sources"]
    )
    names = [s.name for s in sources] + [a["name"] for a in raw["archives"]]
    if len(names) != len(set(names)):
        raise ConfigError("upstream.lock.json contains duplicate source or archive names")
    patches = tuple(Patch(p["file"], p["sha256"], p["applies_to"]) for p in raw["patches"])
    files = [p.file for p in patches]
    if files != sorted(files) or len(files) != len(set(files)):
        raise ConfigError("upstream.lock.json patches must be unique and listed in sorted order")
    for patch in patches:
        if patch.applies_to not in {s.name for s in sources}:
            raise ConfigError(f"patch {patch.file} applies to unknown source {patch.applies_to!r}")
    return UpstreamLock(
        upstream_version=raw["upstream_version"],
        sources=sources,
        archives=tuple(
            Archive(
                a["name"],
                a["url"],
                a["version"],
                a["sha256"],
                a["extract_to"],
                a.get("format", "archive"),
                a.get("recipe", ""),
                a.get("recipe_sha256", ""),
            )
            for a in raw["archives"]
        ),
        patches=patches,
        vendored=tuple(
            VendoredBinary(v["source"], v["path"], v["sha256"], v["arch"])
            for v in raw["vendored_binaries"]
        ),
        excluded_targets=tuple(e["target"] for e in raw["excluded_install_targets"]),
        raw=raw,
    )


def load_toolchain(repo_root: Path) -> ToolchainLock:
    raw = load_validated("toolchain", repo_root / "toolchain.lock.json", repo_root)
    archs: dict[str, ToolchainArch] = {}
    for arch, spec in raw["architectures"].items():
        archs[arch] = ToolchainArch(
            arch=arch,
            fpc_target=spec["fpc_target"],
            fpc_version=spec["fpc"]["version"],
            lazarus_url=spec["lazarus"]["url"],
            lazarus_commit=spec["lazarus"]["commit"],
            lazarus_version=spec["lazarus"]["version"],
            developer_tools={k: tuple(v) for k, v in spec["developer_tools"].items()},
            macos_sdk=tuple(spec["macos_sdk"]),
            build_macos=tuple(spec["build_macos"]),
            min_macos=spec["min_macos"],
            vm=_vm_spec(spec["vm"]) if "vm" in spec else None,
            fpc_url=spec["fpc"].get("git", {}).get("url"),
            fpc_ref=spec["fpc"].get("git", {}).get("ref"),
            fpc_commit=spec["fpc"].get("git", {}).get("commit"),
            fpc_license_files=tuple(spec["fpc"].get("git", {}).get("license_files", ())),
            native_build_revision=spec.get("native_build_revision", ""),
        )
        expected = {"arm64": "aarch64-darwin"}[arch]
        if spec["fpc_target"] != expected:
            raise ConfigError(f"toolchain {arch} must use fpc_target {expected}")
    return ToolchainLock(status=raw["status"], architectures=archs)


def _vm_spec(raw: dict[str, Any]) -> VMSpec:
    tart, ipsw, brew = raw["tart"], raw["ipsw"], raw["homebrew"]
    return VMSpec(
        tart_version=tart["version"],
        tart_url=tart["url"],
        tart_sha256=tart["sha256"],
        tart_team_id=tart["team_id"],
        ipsw_url=ipsw["url"],
        ipsw_sha1=ipsw["sha1"],
        ipsw_version=ipsw["product_version"],
        ipsw_build=ipsw["build"],
        homebrew_version=brew["version"],
        homebrew_url=brew["url"],
        homebrew_sha256=brew["sha256"],
        disk_gb=int(raw["disk_gb"]),
    )


def version_matches(actual: str, accepted: tuple[str, ...]) -> bool:
    """True when actual equals an accepted prefix at a component boundary."""
    return any(actual == prefix or actual.startswith(prefix + ".") for prefix in accepted)
