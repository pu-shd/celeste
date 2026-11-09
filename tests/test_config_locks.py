from __future__ import annotations

import json
from pathlib import Path
from typing import Any

import pytest

from cartes import config, locks
from cartes.errors import ConfigError
from cartes.schemas import validate


def test_real_locks_are_valid(repo_root: Path) -> None:
    up = locks.load_upstream(repo_root)
    tc = locks.load_toolchain(repo_root)
    assert up.source("skychart").url == "ssh://git@github.com/pu-shd/navceleste.git"
    assert up.raw["based_on"]["commit"] == "96b9810c6a5058fa32ee307c64f409e59752800c"
    assert up.raw["based_on"]["ref"] == "refs/tags/4.3-5056"
    assert up.upstream_version == "4.3-5056"
    assert up.patches == ()
    assert set(tc.architectures) == {"arm64"}
    assert "install_nonfree" in up.excluded_targets


def _edit(root: Path, name: str, fn: object) -> None:
    path = root / name
    doc = json.loads(path.read_text())
    fn(doc)  # type: ignore[operator]
    path.write_text(json.dumps(doc))


@pytest.mark.parametrize(
    "mutate",
    [
        lambda d: d["sources"][0].update(commit="main"),
        lambda d: d["sources"][0].update(url="http://github.com/pchev/skychart.git"),
        lambda d: d["sources"][0].update(extra=1),
        lambda d: d["vendored_binaries"].append(
            {
                "source": "skychart",
                "path": "test-only.tgz",
                "sha256": "a" * 64,
                "arch": "x86_64",
                "contents": "test-only invalid architecture",
                "license": "GPL-2.0-or-later",
                "corresponding_source": "https://example.test/source.tar.gz",
            }
        ),
        lambda d: d.update(upstream_version="latest"),
    ],
)
def test_upstream_lock_rejects_invalid(repo_copy: Path, mutate: object) -> None:
    _edit(repo_copy, "upstream.lock.json", mutate)
    with pytest.raises(ConfigError):
        locks.load_upstream(repo_copy)


def test_upstream_lock_rejects_unsorted_patches(repo_copy: Path) -> None:
    patch = {"sha256": "0" * 64, "applies_to": "skychart", "reason": "r"}
    _edit(
        repo_copy,
        "upstream.lock.json",
        lambda d: d.update(
            patches=[{**patch, "file": "0002-b.patch"}, {**patch, "file": "0001-a.patch"}]
        ),
    )
    with pytest.raises(ConfigError, match="sorted"):
        locks.load_upstream(repo_copy)


def test_toolchain_lock_rejects_intel(repo_copy: Path) -> None:
    def add_intel(d: dict) -> None:  # type: ignore[type-arg]
        d["architectures"]["x86_64"] = d["architectures"]["arm64"]

    _edit(repo_copy, "toolchain.lock.json", add_intel)
    with pytest.raises(ConfigError):
        locks.load_toolchain(repo_copy)


def test_version_matching() -> None:
    assert locks.version_matches("27.2", ("27.2",))
    assert locks.version_matches("27.2.1", ("27.2",))
    assert not locks.version_matches("27.20", ("27.2",))
    assert not locks.version_matches("26.5", ("27",))


def test_parse_version() -> None:
    assert config.parse_version("4.3-5054-c1") == ("4.3-5054", 1)
    for bad in ("4.3-5054", "v4.3-5054-c1", "4.3-5054-c1; rm -rf /", "../4.3-5054-c1"):
        with pytest.raises(ConfigError):
            config.parse_version(bad)


def test_missing_and_invalid_env() -> None:
    with pytest.raises(ConfigError, match="CARTES_STATE_ROOT"):
        config.common({})
    with pytest.raises(ConfigError, match="absolute"):
        config.common({"CARTES_STATE_ROOT": "relative/dir"})
    with pytest.raises(ConfigError, match="SHA-1"):
        config.sign(
            {
                "CARTES_SIGN_ROOT": "/x",
                "CARTES_SIGN_IDENTITY": "Developer ID",
                "CARTES_TEAM_ID": "ABCDE12345",
            }
        )
    with pytest.raises(ConfigError, match="Team ID"):
        config.sign(
            {"CARTES_SIGN_ROOT": "/x", "CARTES_SIGN_IDENTITY": "A" * 40, "CARTES_TEAM_ID": "abc"}
        )
    with pytest.raises(ConfigError, match="CARTES_BUILD_USER"):
        config.build({"CARTES_BUILD_ROOT": "/b", "CARTES_BUILD_USER": "bad user"})
    assert config.common({"CARTES_STATE_ROOT": "/s"}).arch == "arm64"


def test_roots_must_not_overlap() -> None:
    with pytest.raises(ConfigError):
        config.check_root_separation(Path("/w"), Path("/w/sign"), Path("/state"))
    config.check_root_separation(Path("/w/build"), Path("/w/sign"), Path("/w/state"))


FIXTURE = Path(__file__).parent / "fixtures" / "release-record.json"


def test_release_record_fixture_is_valid(repo_root: Path) -> None:
    validate("release", json.loads(FIXTURE.read_text()), repo_root, label="fixture")


@pytest.mark.parametrize(
    "mutate",
    [
        lambda d: d["notarization"][0].update(status="Invalid"),
        lambda d: d["verification"][0].update(result="fail"),
        lambda d: d["native_tests"]["final"].update(failed=1),
        lambda d: d["native_tests"]["candidate"].update(passed=0),
        lambda d: d["ci"]["checks"][0].update(conclusion="skipped"),
        lambda d: d.update(architecture="x86_64"),
        lambda d: d["stages"].pop("published"),
        lambda d: d.update(distribution=[]),
        lambda d: d["signing"].update({"unexpected_field": "x"}),
    ],
)
def test_release_record_rejects_unproven_release(repo_root: Path, mutate: Any) -> None:
    doc = json.loads(FIXTURE.read_text())
    mutate(doc)
    with pytest.raises(ConfigError):
        validate("release", doc, repo_root, label="mutated")


def test_private_fork_url_and_origin_are_validated(repo_copy: Path) -> None:
    def update(doc: dict[str, Any]) -> None:
        doc["sources"][0]["url"] = "ssh://git@github.com/pu-shd/navceleste.git"
        doc["based_on"] = {
            "url": "https://github.com/pchev/skychart.git",
            "ref": "refs/tags/4.3-5054",
            "commit": "b2e4038f70bdff0cf994846aea39dff2c05a03bc",
        }

    _edit(repo_copy, "upstream.lock.json", update)
    lock = locks.load_upstream(repo_copy)
    assert lock.source("skychart").url == "ssh://git@github.com/pu-shd/navceleste.git"


@pytest.mark.parametrize(
    "url",
    [
        "ssh://git@evil.example/pu-shd/navceleste.git",
        "ssh://root@github.com/pu-shd/navceleste.git",
        "ssh://git@github.com/other/navceleste.git",
        "ssh://git@github.com/pu-shd/navceleste.git;id",
    ],
)
def test_private_fork_transport_rejects_untrusted_urls(repo_copy: Path, url: str) -> None:
    _edit(repo_copy, "upstream.lock.json", lambda d: d["sources"][0].update(url=url))
    with pytest.raises(ConfigError):
        locks.load_upstream(repo_copy)


def test_based_on_requires_an_exact_commit(repo_copy: Path) -> None:
    _edit(
        repo_copy,
        "upstream.lock.json",
        lambda d: d.update(
            based_on={
                "url": "https://github.com/pchev/skychart.git",
                "ref": "refs/tags/4.3-5054",
                "commit": "main",
            }
        ),
    )
    with pytest.raises(ConfigError):
        locks.load_upstream(repo_copy)
