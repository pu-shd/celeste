from __future__ import annotations

import json
import plistlib
import stat
from pathlib import Path

import pytest

from cartes.branding import IDENTITY_FILENAME, apply_to_distribution, load, validate_distribution
from cartes.errors import IntegrityError


@pytest.fixture
def source(tmp_path: Path) -> Path:
    from tests.branding_fixtures import write_source

    return write_source(tmp_path)


def test_packaging_reads_identity_from_the_pascal_unit_without_executing_it(source: Path) -> None:
    identity = load(source)
    assert identity.name == "Example Observatory"
    assert identity.slug == "observatory"
    assert identity.data_directory == identity.name
    assert identity.bundle_ids == (
        "org.example.observatory",
        "org.example.observatory.varobs",
        "org.example.observatory.catgen",
    )
    assert identity.constants["AboutContributors"] == identity.name + " contributors"
    assert identity.constants["AboutDisclaimer"] == "Independent; not endorsed by upstream."
    with pytest.raises(TypeError):
        identity.constants["ProductName"] = "changed"  # type: ignore[index]


@pytest.mark.parametrize(
    "change",
    [
        "missing",
        "symlink",
        "duplicate",
        "unknown_expression",
        "unsafe_name",
        "unsafe_slug",
        "duplicate_id",
        "foreign_companion_id",
        "http_url",
        "credential_url",
        "control_character",
    ],
)
def test_missing_unsafe_or_unparsed_identity_fails_closed(source: Path, change: str) -> None:
    unit = source / "skychart/cu_branding.pas"
    text = unit.read_text()
    if change == "missing":
        unit.unlink()
    elif change == "symlink":
        original = source / "original.pas"
        unit.rename(original)
        unit.symlink_to(original)
    else:
        if change == "duplicate":
            text = text.replace("const\n", "const\n ProductName = 'Other';\n")
        elif change == "unknown_expression":
            text = text.replace(
                "ProductDataDirectoryName = ProductName",
                "ProductDataDirectoryName = GetEnvironmentVariable('HOME')",
            )
        elif change == "unsafe_name":
            text = text.replace("'Example Observatory'", "'../../outside'")
        elif change == "unsafe_slug":
            text = text.replace("'observatory'", "'UpperCase'")
        elif change == "duplicate_id":
            text = text.replace("'org.example.observatory.varobs'", "'org.example.observatory'")
        elif change == "foreign_companion_id":
            text = text.replace("'org.example.observatory.varobs'", "'org.foreign.other'")
        elif change == "http_url":
            text = text.replace("https://", "http://")
        elif change == "credential_url":
            text = text.replace("https://example.invalid/", "https://secret@example.invalid/")
        else:
            text = text.replace("'observatory'", "'obser\nvatory'")
        unit.write_text(text)
    with pytest.raises(IntegrityError):
        load(source)


@pytest.fixture
def distribution(tmp_path: Path) -> Path:
    from tests.branding_fixtures import upstream_distribution

    return upstream_distribution(tmp_path)


def test_distribution_identity_changes_keep_compiled_bytes_modes_and_scientific_data(
    source: Path, distribution: Path
) -> None:
    identity = load(source)
    result = apply_to_distribution(distribution, identity)
    expected = [
        (identity.name, identity.slug, identity.bundle_ids[0]),
        (identity.name + " VarObs", identity.slug + "-varobs", identity.bundle_ids[1]),
        (identity.name + " CatGen", identity.slug + "-catgen", identity.bundle_ids[2]),
    ]
    assert len(result) == 3
    for name, executable, identifier in expected:
        contents = distribution / (name + ".app") / "Contents"
        info = plistlib.loads((contents / "Info.plist").read_bytes())
        assert info["CFBundleName"] == info["CFBundleDisplayName"] == name
        assert info["CFBundleIdentifier"] == identifier
        assert info["CFBundleExecutable"] == executable
        assert identity.constants["AboutAttribution"] in info["NSHumanReadableCopyright"]
        binary = contents / "MacOS" / executable
        assert stat.S_IMODE(binary.stat().st_mode) == 0o755
        assert binary.read_bytes().startswith(b"recorded native")
    assert not (distribution / "skychart.app").exists()
    assert not (distribution / "varobs.app").exists()
    assert not (distribution / "catgen").exists()
    assert (distribution / "data/facts.txt").read_text() == "unchanged scientific data"


@pytest.mark.parametrize(
    "change",
    ["missing_catgen", "unexpected_app", "destination_exists", "symlink", "unparsed_executable"],
)
def test_distribution_transform_rejects_incomplete_or_unsafe_inputs_before_mutation(
    source: Path, distribution: Path, change: str
) -> None:
    if change == "missing_catgen":
        (distribution / "catgen").unlink()
    elif change == "unexpected_app":
        (distribution / "unexpected.app").mkdir()
    elif change == "destination_exists":
        (distribution / "Example Observatory.app").mkdir()
    elif change == "symlink":
        (distribution / "data/link").symlink_to(source)
    else:
        path = distribution / "varobs.app/Contents/Info.plist"
        info = plistlib.loads(path.read_bytes())
        info["CFBundleExecutable"] = "../../outside"
        path.write_bytes(plistlib.dumps(info))
    with pytest.raises(IntegrityError):
        apply_to_distribution(distribution, load(source))
    assert (distribution / "skychart.app/Contents/MacOS/skychart").is_file()
    assert (distribution / "varobs.app/Contents/MacOS/varobs").is_file()


def test_companion_names_and_executables_are_read_from_the_unit_not_reconstructed(
    source: Path, distribution: Path
) -> None:
    unit = source / "skychart/cu_branding.pas"
    unit.write_text(
        unit.read_text()
        .replace("VarObsName = ProductName + ' VarObs'", "VarObsName = 'Observation Console'")
        .replace(
            "VarObsExecutable = ProductSlug + '-varobs'", "VarObsExecutable = 'observation-console'"
        )
    )
    apply_to_distribution(distribution, load(source))
    assert (distribution / "Observation Console.app/Contents/MacOS/observation-console").is_file()


def test_transformed_distribution_carries_source_bound_identity_and_checks_every_app(
    source: Path, distribution: Path
) -> None:
    identity = load(source)
    apply_to_distribution(distribution, identity)
    recorded = validate_distribution(distribution, expected=identity)
    assert recorded.constants == identity.constants
    assert len(recorded.source_unit_sha256) == 64
    metadata = json.loads((distribution / IDENTITY_FILENAME).read_text())
    assert metadata["source_unit_sha256"] == recorded.source_unit_sha256
    app = recorded.applications[2]
    path = distribution / app.bundle_name / "Contents/Info.plist"
    info = plistlib.loads(path.read_bytes())
    info["CFBundleIdentifier"] = "org.foreign.wrong"
    path.write_bytes(plistlib.dumps(info))
    with pytest.raises(IntegrityError):
        validate_distribution(distribution, expected=identity)


@pytest.mark.parametrize(
    "change", ["missing", "schema", "malformed", "duplicate_id", "wrong_source"]
)
def test_unparsed_or_source_inconsistent_generated_identity_is_rejected(
    source: Path, distribution: Path, change: str
) -> None:
    identity = load(source)
    apply_to_distribution(distribution, identity)
    path = distribution / IDENTITY_FILENAME
    data = json.loads(path.read_text())
    if change == "missing":
        path.unlink()
    elif change == "malformed":
        path.write_text("{not JSON}")
    else:
        if change == "schema":
            data["schema_version"] = True
        elif change == "duplicate_id":
            data["constants"]["VarObsBundleID"] = data["constants"]["ProductBundleID"]
        else:
            data["source_unit_sha256"] = "0" * 64
        path.write_text(json.dumps(data))
    with pytest.raises(IntegrityError):
        validate_distribution(distribution, expected=identity)


def test_dmg_uses_generated_identity_for_layout_and_installation_instructions(
    source: Path, distribution: Path, tmp_path: Path
) -> None:
    from cartes import package
    from tests.fakes import FakeRunner

    identity = load(source)
    apply_to_distribution(distribution, identity)
    observed = {}
    dest = tmp_path / "candidate.dmg"

    def image(argv: list[str]) -> tuple[int, str, str]:
        staging = Path(argv[argv.index("-srcfolder") + 1])
        observed["readme"] = (staging / "README.txt").read_text()
        observed["volume"] = argv[argv.index("-volname") + 1]
        dest.write_bytes(b"mock image")
        return 0, "", ""

    runner = FakeRunner().on("/usr/bin/ditto").on("/usr/bin/hdiutil", fn=image)
    package.create_dmg(runner, distribution, dest, "4.3-5056-c6", "arm64", "source.tar.gz")
    copy = next(argv for argv in runner.calls if argv[0] == "/usr/bin/ditto")
    assert Path(copy[-1]).name == identity.name
    assert observed["volume"] == identity.name + " 4.3-5056-c6"
    assert identity.name + "/" + identity.applications[0].bundle_name in observed["readme"]
    assert "Cartes du Ciel/skychart.app" not in observed["readme"]


def _version_unit(root: Path, text: str) -> Path:
    unit = root / "skychart/cdc_version.inc"
    unit.parent.mkdir(parents=True, exist_ok=True)
    unit.write_text(text)
    return root


def test_config_version_reads_cdcver(tmp_path: Path) -> None:
    from cartes.branding import config_version

    root = _version_unit(
        tmp_path, "const\n  cdcbeta = true;\n  cdcversion = '4.3';\n  cdcver = '4.3u';\n"
    )
    assert config_version(root) == "4.3u"


@pytest.mark.parametrize(
    "text",
    ["const\n  cdcversion = '4.3';\n", "  cdcver = '4.3u';\n  cdcver = '4.3v';\n"],
)
def test_config_version_needs_exactly_one_cdcver(tmp_path: Path, text: str) -> None:
    from cartes.branding import config_version

    with pytest.raises(IntegrityError, match="cdcver exactly once"):
        config_version(_version_unit(tmp_path, text))


def test_config_version_check_names_a_stale_test_profile(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    """Regression: SkyChart 4.3-5070 raised cdcver to 4.3u while the test profiles still
    said 4.3t, and the native GUI checks failed with a 10x10 chart. prepare now stops
    first and says which constant to update."""
    from cartes import config
    from cartes.branding import check_config_version

    root = _version_unit(tmp_path, "  cdcver = '4.3u';\n")
    monkeypatch.setattr(config, "PROFILE_CONFIG_VERSION", "4.3t")
    with pytest.raises(IntegrityError, match=r"settings version is 4\.3u.*use 4\.3t"):
        check_config_version(root)
    monkeypatch.setattr(config, "PROFILE_CONFIG_VERSION", "4.3u")
    check_config_version(root)
