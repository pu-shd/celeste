from __future__ import annotations

from pathlib import Path

import pytest

from cartes.branding import load
from cartes.errors import IntegrityError


@pytest.fixture
def source(tmp_path: Path) -> Path:
    unit = tmp_path / "skychart/cu_branding.pas"
    unit.parent.mkdir()
    unit.write_text("""unit cu_branding;
{$mode objfpc}{$H+}
interface
const
 ProductName = 'Example Observatory';
 ProductSlug = 'observatory';
 ProductBundleID = 'org.example.observatory';
 VarObsBundleID = 'org.example.observatory.varobs';
 CatGenBundleID = 'org.example.observatory.catgen';
 ProductHomeURL = 'https://example.invalid/project';
 ProductSupportURL = 'https://example.invalid/project/issues';
 ProductHelpURL = 'https://example.invalid/project#readme';
 ProductReleasesURL = 'https://example.invalid/project/releases';
 ProductDataDirectoryName = ProductName;
 AboutContributors = ProductName + ' contributors';
 AboutAttribution = 'Based on an upstream application.';
 AboutDisclaimer = 'Independent; not endorsed by upstream.';
function ProductUserAgent(const Version: String): String;
implementation
end.
""")
    return tmp_path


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
