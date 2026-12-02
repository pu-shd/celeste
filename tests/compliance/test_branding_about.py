# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_about_form_uses_central_identity_and_retains_visible_required_credit() -> None:
    form = (ROOT / "skychart/pu_about.pas").read_text()
    for reference in ("cu_branding", "AboutAttribution", "AboutCopyright", "AboutDisclaimer"):
        assert reference in form, "About identity is missing: " + reference
    assert "TitleLabel.Caption := ProductName" in form
    assert "made using RemObjects Pascal Script" in form
    assert "ScriptCredit.Caption := PascalScriptCreditLine" in form
    assert "ExecuteFile(ProductLicenseURL)" in form
    resource = (ROOT / "skychart/pu_about.lfm").read_text()
    assert "Picture.Data" not in resource
    assert "TPageControl" not in resource
    assert "Caption = 'Close'" not in resource


def test_native_about_branding_is_required_alongside_existing_credit_vectors() -> None:
    script = (ROOT / "scripts/about-credit.sh").read_text()
    assert "tests/notices/branding.pas" in script
    assert '"$binary_root/branding"' in script


def test_splash_uses_central_product_identity_before_translations_load() -> None:
    splash = (ROOT / "skychart/pu_splash.pas").read_text()
    assert "Label1.Caption := ProductName" in splash
    assert "AboutAttribution" in splash
    assert "ProductVersion" in splash
    form = (ROOT / "skychart/pu_splash.lfm").read_text()
    assert "Cartes du Ciel" not in form
    assert "Picture.Data" not in form
