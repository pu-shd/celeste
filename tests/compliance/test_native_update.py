# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Setup > Update is laid out with SwiftUI on macOS, over the hidden
Lazarus page. These checks keep the layout and the page in step and keep
the change out of Linux and upstream."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupUpdate.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/fu_config_internet.lfm").read_text(encoding="latin-1")
CODE = (ROOT / "skychart/fu_config_internet.pas").read_text(encoding="latin-1")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

OBJECTS = set(re.findall(r"^\s*object (\w+): T\w+", PAGE, re.M))
TABS = re.findall(r"^\s*object (\w+): TTabSheet", PAGE, re.M)
BUTTONS = set(re.findall(r"^\s*object (\w+): TButton", PAGE, re.M))


def test_every_control_the_layout_names_is_on_the_page() -> None:
    """The bridge reads an unknown name as empty instead of failing, so a
    renamed Lazarus control would leave a blank row or a dead button."""
    # Section titles, button titles and tooltips are words shown as they
    # are, not controls.
    layout = re.sub(r'(SectionTitle\(text:|withTitle:|setToolTip\() ?"[^"]*"', "", LAYOUT)
    names = set(re.findall(r'"([A-Za-z]\w*)"', layout))
    assert len(names) >= 30
    assert names - OBJECTS == set()


def test_every_setting_and_button_is_shown() -> None:
    """Hiding the page must not hide a setting: every button, check box,
    field, list and grid on it has a place in the layout."""
    kinds = r"TButton|TCheckBox|TEdit|TMemo|TComboBox|TStringGrid"
    controls = set(re.findall(rf"^\s*object (\w+): (?:{kinds})\b", PAGE, re.M))
    # Section titles, button titles and tooltips are words shown as they
    # are, not controls.
    layout = re.sub(r'(SectionTitle\(text:|withTitle:|setToolTip\() ?"[^"]*"', "", LAYOUT)
    names = set(re.findall(r'"([A-Za-z]\w*)"', layout))
    assert len(controls) == 25
    assert controls - names == set()
    assert len(BUTTONS) == 11


def test_every_tab_is_shown_in_order() -> None:
    """The tab view's selection is the page's tab index, so its tags must
    follow the page's tabs; Celeste opens the window at a given tab."""
    tags = re.findall(r'label\("(Page\w+)"\)\) \}\n\s*\.tag\((\d)\)', LAYOUT)
    assert [name for name, _ in tags] == TABS
    assert [int(tag) for _, tag in tags] == list(range(len(TABS)))
    assert len(TABS) == 4


def test_url_lists_keep_urls_as_typed() -> None:
    """A smart quote or dash put in a URL as it is typed would break the
    download, and the memos keep their lines only when left, so each change
    goes to the page as it is typed. The lists are tables whose entries are
    edited in place, in the field editor these settings are turned off in."""
    for setting in (
        "isAutomaticQuoteSubstitutionEnabled = false",
        "isAutomaticDashSubstitutionEnabled = false",
        "isAutomaticTextReplacementEnabled = false",
        "isAutomaticLinkDetectionEnabled = false",
    ):
        assert setting in LAYOUT
    assert "textShouldBeginEditing fieldEditor: NSText" in LAYOUT
    assert "func controlTextDidChange" in LAYOUT
    for memo in ("CometUrlList", "AsteroidUrlList", "TLEUrlList"):
        assert f"OnExit = {memo}Exit" in PAGE
    assert "TExitAccess(C).OnExit(C);" in UNIT


def test_online_pictures_grid_is_kept_when_a_cell_is_set() -> None:
    """The online pictures grid copies its cells into the settings only in
    OnEditingDone, so setting a cell must end editing."""
    done = re.search(r"procedure Tf_config_internet\.DSSpicturesEditingDone.*?\nend;", CODE, re.S)
    assert done and "cdss.DSSurl[i, 1] := DSSpictures.Cells[1, i];" in done.group(0)
    assert "OnEditingDone = DSSpicturesEditingDone" in PAGE
    set_cell = re.search(r"procedure TSetupControls\.SetCell.*?\nend;", UNIT, re.S)
    assert set_cell and "Grid.OnEditingDone(Grid);" in set_cell.group(0)


def test_proxy_password_is_a_secure_field() -> None:
    assert re.search(r'SetupSecureField\(model: model, name: "proxypass"', LAYOUT)
    assert "SecureField(" in LAYOUT


def test_update_window_uses_the_layout_on_macos_only() -> None:
    block = re.search(
        r"TLiveSettings\.Attach\(ConfigInternet, ConfigInternet\.Panel1, "
        r"ConfigInternet\.Button2Click\);\n(.*?)\{\$endif\}",
        MAIN,
        re.S,
    )
    assert block
    assert (
        "ShowNativeSetup(ConfigInternet, ConfigInternet.f_config_internet1, 'update');"
        in block.group(1)
    )
    assert re.search(r'case "update":\n[^\n]*UpdateSetup\(model: model\)', BRIDGE)


def test_swift_source_is_built_and_checked() -> None:
    assert "skychart/macos/SetupUpdate.swift" in BUILD
    assert "macos/SetupUpdate.swift" in MAKEFILE
    assert "skychart/macos/SetupUpdate.swift" in SUITE
