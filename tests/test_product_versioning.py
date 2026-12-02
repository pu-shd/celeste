import plistlib
from pathlib import Path

import pytest

from cartes import branding, build, config, package
from cartes.errors import ConfigError, IntegrityError
from tests.branding_fixtures import upstream_distribution, write_source


def versioned_source(root: Path) -> Path:
    write_source(root)
    unit = root / "skychart/cu_branding.pas"
    unit.write_text(
        unit.read_text().replace(
            " ProductSlug = 'observatory';",
            """ ProductSlug = 'observatory';
 ProductVersion = '1.0.0-rc.1';
 ProductShortVersion = '1.0.0';
 ProductBundleVersion = '1.0.0fc1';
 ProductUpstreamVersion = '4.3-5056';""",
        )
    )
    return root


def test_product_candidate_version_is_distinct_from_the_upstream_counter() -> None:
    assert config.parse_version("1.0.0-rc.1") == ("1.0.0", 1)
    assert config.parse_version("1.0.0-rc.255") == ("1.0.0", 255)
    assert config.parse_version("1.0.1") == ("1.0.1", 0)
    assert config.parse_version("4.3-5056-c8") == ("4.3-5056", 8)


@pytest.mark.parametrize(
    "version",
    [
        "1.0.0-rc.0",
        "1.0.0-rc.256",
        "01.0.0-rc.1",
        "1.00.0-rc.1",
        "1.0.0-rc.01",
        "1.100.0-rc.1",
        "1.100.0",
        "1.0.01",
        "v1.0.1",
        "1.0.0-rc.1/../x",
        "1.0.0-rc.1;exit",
        "1.0.0-rc.1\n",
        "v1.0.0-rc.1",
    ],
)
def test_product_version_rejects_ambiguous_or_unsafe_candidates(version: str) -> None:
    with pytest.raises(ConfigError):
        config.parse_version(version)


def test_product_version_fields_and_all_bundles_match_the_canonical_unit(tmp_path: Path) -> None:
    identity = branding.load(versioned_source(tmp_path / "source"))
    dist = upstream_distribution(tmp_path)
    branding.apply_to_distribution(dist, identity)
    assert identity.version == "1.0.0-rc.1"
    assert len(build.set_bundle_versions(dist, "4.3-5056", identity=identity)) == 3
    for app in identity.applications:
        info = plistlib.loads((dist / app.bundle_name / "Contents/Info.plist").read_bytes())
        assert info["CFBundleShortVersionString"] == "1.0.0"
        assert info["CFBundleVersion"] == "1.0.0fc1"
    branding.validate_release_version(identity, "1.0.0-rc.1", "4.3-5056")
    with pytest.raises(IntegrityError):
        branding.validate_release_version(identity, "1.0.0-rc.2", "4.3-5056")
    with pytest.raises(IntegrityError):
        branding.validate_release_version(identity, "1.0.0-rc.1", "4.3-5054")
    app = identity.applications[0]
    plist = dist / app.bundle_name / "Contents/Info.plist"
    info = plistlib.loads(plist.read_bytes())
    info["CFBundleVersion"] = "1.0.0fc2"
    plist.write_bytes(plistlib.dumps(info))
    with pytest.raises(IntegrityError):
        branding.validate_distribution(dist, expected=identity)


@pytest.mark.parametrize(
    "key,value",
    [
        ("ProductVersion", "1.0.0-rc.2"),
        ("ProductShortVersion", "1.0.1"),
        ("ProductBundleVersion", "1.0.0fc0"),
        ("ProductUpstreamVersion", "../4.3-5056"),
    ],
)
def test_inconsistent_canonical_version_fields_fail_closed(
    tmp_path: Path, key: str, value: str
) -> None:
    source = versioned_source(tmp_path / "source")
    unit = source / "skychart/cu_branding.pas"
    import re

    unit.write_text(
        re.sub(r"(" + key + r" = ')[^']+(';)", lambda m: m[1] + value + m[2], unit.read_text())
    )
    with pytest.raises(IntegrityError):
        branding.load(source)


def test_product_version_uses_the_same_slug_for_every_artifact(tmp_path: Path) -> None:
    identity = branding.load(versioned_source(tmp_path / "source"))
    names = package.dist_names("1.0.0-rc.1", "arm64", identity=identity)
    assert names["dmg"] == "observatory-1.0.0-rc.1-macos-arm64.dmg"
    assert all(name.startswith("observatory-1.0.0-rc.1-") for name in names.values())
    with pytest.raises(IntegrityError):
        package.dist_names("1.0.0-rc.1", "arm64")


def test_archived_source_product_revision_does_not_duplicate_the_version() -> None:
    result = build.revision_include("const RevisionStr = '';\n", "1.0.0-rc.1", "a" * 40)
    assert result == "const RevisionStr = 'gaaaaaaaaaaaa';\n"


def test_release_record_requires_product_metadata_for_product_candidates(
    tmp_path: Path, repo_root: Path
) -> None:
    import json

    from cartes.schemas import validate

    identity = branding.load(versioned_source(tmp_path / "source"))
    record = json.loads((repo_root / "tests/fixtures/release-record.json").read_text())
    record["version"] = "1.0.0-rc.1"
    with pytest.raises(ConfigError):
        validate("release", record, repo_root, label="product fixture")
    record["product"] = branding.release_record(identity)
    validate("release", record, repo_root, label="product fixture")
    del record["product"]["branding_source_sha256"]
    with pytest.raises(ConfigError):
        validate("release", record, repo_root, label="product fixture")


def test_draft_release_notes_use_canonical_identity_and_preserve_attribution(
    tmp_path: Path,
) -> None:
    from cartes import stages

    identity = branding.load(versioned_source(tmp_path / "source"))
    prepared = {"sources": [{"name": "skychart", "commit": "a" * 40}], "packaging_commit": "b" * 40}
    text = stages.release_notes("1.0.0-rc.1", prepared, identity=identity)
    assert "Example Observatory 1.0.0-rc.1" in text
    assert "modified version of SkyChart" in text and "not endorsed" in text
    assert identity.constants["ProductSupportURL"] in text
    assert "GPL-3.0-or-later" in text and "4.3-5056" in text
    with pytest.raises(IntegrityError):
        stages.release_notes("1.0.0-rc.2", prepared, identity=identity)


def test_dmg_readme_is_rendered_from_the_canonical_product_identity(tmp_path: Path) -> None:
    identity = branding.load(versioned_source(tmp_path / "source"))
    text = package.dmg_readme(
        identity, "1.0.0-rc.1", "arm64", "observatory-1.0.0-rc.1-source.tar.gz"
    )
    assert "Example Observatory 1.0.0-rc.1" in text
    assert "modified version of SkyChart" in text and "not endorsed" in text
    assert "Example Observatory/Example Observatory.app" in text
    assert identity.constants["ProductSupportURL"] in text
    assert "GPL-3.0-or-later" in text
    with pytest.raises(IntegrityError):
        package.dmg_readme(identity, "1.0.0-rc.2", "arm64", "source.tar.gz")


def test_manual_report_routes_only_to_the_canonical_bundle_with_mocked_processes(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    from types import SimpleNamespace

    from cartes import nativetest
    from cartes.boundary import Check

    identity = branding.load(versioned_source(tmp_path / "source"))
    dist = upstream_distribution(tmp_path)
    branding.apply_to_distribution(dist, identity)
    launches: list[Path] = []
    crashes: list[tuple[str, ...]] = []
    opened: list[list[str]] = []

    def fake_launch(path: Path) -> Check:
        launches.append(path)
        return Check("launch.observatory", "pass", "mocked")

    def fake_open(args: list[str]) -> SimpleNamespace:
        opened.append(args)
        return SimpleNamespace(wait=lambda: 0)

    def fake_crashes(start: float, names: tuple[str, ...]) -> list[str]:
        crashes.append(names)
        return []

    monkeypatch.setattr(nativetest, "launch_check", fake_launch)
    monkeypatch.setattr("cartes.nativetest.subprocess.Popen", fake_open)
    monkeypatch.setattr(nativetest, "crash_reports_since", fake_crashes)
    monkeypatch.setattr(nativetest, "toolchain_present", lambda: False)
    report = nativetest.make_report("candidate", "a" * 64, "arm64", dist, lambda question: "y")
    assert launches == [dist / "Example Observatory.app/Contents/MacOS/observatory"]
    assert opened == [["/usr/bin/open", "-W", "-n", str(dist / "Example Observatory.app")]]
    assert crashes == [("observatory", "observatory-varobs", "observatory-catgen", "xplanet")]
    assert {row["name"]: row["result"] for row in report["checks"]}["launch.skychart"] == "pass"


def test_stable_product_matches_bundle_artifacts_and_evidence(
    tmp_path: Path, repo_root: Path
) -> None:
    import json

    from cartes.schemas import validate

    source = versioned_source(tmp_path / "source")
    unit = source / "skychart/cu_branding.pas"
    unit.write_text(
        unit.read_text()
        .replace("1.0.0-rc.1", "1.0.1")
        .replace("1.0.0fc1", "1.0.1")
        .replace("'1.0.0'", "'1.0.1'")
    )
    identity = branding.load(source)
    branding.validate_release_version(identity, "1.0.1", "4.3-5056")
    assert package.dist_names("1.0.1", "arm64", identity=identity)["dmg"] == (
        "observatory-1.0.1-macos-arm64.dmg"
    )
    dist = upstream_distribution(tmp_path)
    branding.apply_to_distribution(dist, identity)
    assert len(build.set_bundle_versions(dist, "4.3-5056", identity=identity)) == 3
    for app in identity.applications:
        info = plistlib.loads((dist / app.bundle_name / "Contents/Info.plist").read_bytes())
        assert info["CFBundleShortVersionString"] == info["CFBundleVersion"] == "1.0.1"

    record = json.loads((repo_root / "tests/fixtures/release-record.json").read_text())
    record["version"] = "1.0.1"
    with pytest.raises(ConfigError):
        validate("release", record, repo_root, label="stable fixture")
    record["product"] = branding.release_record(identity)
    validate("release", record, repo_root, label="stable fixture")
