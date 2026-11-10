# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def text(name: str) -> str:
    return (ROOT / name).read_bytes().decode("latin1")


def test_application_download_user_agents_reference_the_canonical_function() -> None:
    for name in ("pu_main", "cu_httpdownload", "fu_config_solsys", "pu_updcatalog"):
        source = text("skychart/" + name + ".pas")
        assert "'Skychart/'" not in source
        assert "ProductUserAgent(cdcversion + '-' + RevisionStr)" in source


def test_generic_download_component_gets_the_product_default_before_app_initialization() -> None:
    component = text("skychart/component/downloaddialog/downloaddialog.pas")
    assert "http.UserAgent := DefaultDownloadUserAgent;" in component
    main = text("skychart/cdc.lpr")
    assert main.index("DefaultDownloadUserAgent := ProductUserAgent(") < main.index(
        "Application.Initialize;"
    )


def test_home_support_release_actions_and_samp_metadata_reference_central_identity() -> None:
    constants = text("skychart/u_constant.pas")
    assert "URL_WebHome = ProductHomeURL;" in constants
    assert "URL_Maillist = ProductSupportURL;" in constants
    assert "URL_BugTracker = ProductSupportURL;" in constants
    main = text("skychart/pu_main.pas")
    start = main.index("procedure Tf_main.MenuUpdSoftClick(Sender: TObject);")
    finish = main.index("procedure Tf_main.ToolBarFOVResize", start)
    method = main[start:finish]
    assert "ExecuteFile(ProductReleasesURL);" in method
    assert "ap-i.net" not in method and "sourceforge.net" not in method
    for assignment in (
        "samp.appname := ProductName;",
        "samp.appdesc := ProductSampDescription;",
        "samp.appicon := '';",
        "samp.appdoc := ProductHelpURL;",
    ):
        assert assignment in main


def test_online_help_uses_one_canonical_destination_without_appending_old_topics() -> None:
    assert "aHelpDB.BaseURL := ProductHelpURL;" in text("skychart/u_help.pas")
    helper = text("skychart/cu_branding_help.pas")
    assert "inherited ShowURL(ProductHelpURL, Title, ErrMsg)" in helper
    assert "UseProductHelpDatabase(HTMLHelpDatabase1);" in text("skychart/pu_main.pas")
