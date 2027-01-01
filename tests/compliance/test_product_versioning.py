# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_product_versions_have_one_canonical_definition_and_preserve_upstream_schema() -> None:
    identity = (ROOT / "skychart/cu_branding.pas").read_text()
    for name, value in {
        "ProductVersion": "1.3.0",
        "ProductShortVersion": "1.3.0",
        "ProductBundleVersion": "1.3.0",
        "ProductUpstreamVersion": "4.3-5070",
    }.items():
        assert f"{name} = '{value}';" in identity
        native = (ROOT / "tests/notices/versioning.pas").read_text()
        assert f"Require({name} = '{value}'," in native
    assert "cdcver = '4.3u';" in (ROOT / "skychart/cdc_version.inc").read_text()
    assert "{$i cdc_version.inc}" in (ROOT / "skychart/u_constant.pas").read_text()
    # Upstream compares Xplanet's own version with '1.3.0'; that is not
    # Celeste's version, so those lines do not count as a second definition.
    for path in (ROOT / "skychart").rglob("*.pas"):
        if path.name != "cu_branding.pas":
            for line in path.read_text(encoding="latin1").splitlines():
                if "Xplanetversion" not in line:
                    assert "'1.3.0'" not in line, path


def test_product_display_and_network_versions_reference_the_canonical_unit() -> None:
    main = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin1")
    assert "WriteTrace('Program version : ' + ProductBuildLabel(RevisionStr))" in main
    assert "VersionLabel.Caption := rsVersion + blank + ProductBuildLabel(RevisionStr)" in (
        ROOT / "skychart/pu_about.pas"
    ).read_text(encoding="latin1")
    for name in (
        "cdc.lpr",
        "cu_httpdownload.pas",
        "fu_config_solsys.pas",
        "pu_updcatalog.pas",
        "pu_main.pas",
    ):
        text = (ROOT / "skychart" / name).read_text(encoding="latin1")
        assert "ProductUserAgent(ProductVersion)" in text
        assert "ProductUserAgent(cdcversion" not in text
