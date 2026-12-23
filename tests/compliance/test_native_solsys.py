# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Setup > Solar System is laid out with SwiftUI on macOS, over the hidden
Lazarus page, which still loads, downloads and deletes. These checks keep
the layout and the page in step and keep the change out of Linux and
upstream."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupSolarSystem.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
LIVE = (ROOT / "skychart/cu_live_settings.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/fu_config_solsys.lfm").read_text(encoding="latin-1")
CODE = (ROOT / "skychart/fu_config_solsys.pas").read_text(encoding="latin-1")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

OBJECTS = set(re.findall(r"^\s*object (\w+): T\w+", PAGE, re.M))
# Quoted text in the layout that is not a control's name: an SF Symbol,
# the "DE" before an ephemeris number, and the page's "Past" caption quoted
# in a comment.
NOT_NAMES = {"minus", "DE", "Past"}


def test_every_control_the_layout_names_is_on_the_page() -> None:
    """The bridge reads an unknown name as empty instead of failing, so a
    renamed Lazarus control would leave a blank row or a dead button."""
    names = set(re.findall(r'"([A-Za-z]\w*)"', LAYOUT)) - NOT_NAMES
    assert len(names) >= 120
    assert names - OBJECTS == set()


def test_every_tab_of_the_page_is_shown() -> None:
    """Nothing is left out: each top tab, and each tab of the Comets and
    Asteroids tabs but the one the page hides itself."""
    for page in ("Page1", "Page2", "Page3", "Page4", "Page5"):
        assert f'model.label("{page}")' in LAYOUT
    for tab in ("comsetting", "comload", "comdelete", "Addsinglecom"):
        assert f'"{tab}"' in LAYOUT
    for tab in ("astsetting", "astload", "astprepare", "AddsingleAst"):
        assert f'"{tab}"' in LAYOUT
    hidden = re.search(r"object astdelete: TTabSheet.*?TabVisible = False", PAGE, re.S)
    assert hidden and '"astdelete"' not in LAYOUT
    # The picker tags each tab with its own index, skipping the hidden one.
    assert '(2, "astprepare"), (4, "AddsingleAst")' in LAYOUT


def test_page_controls_follow_the_page() -> None:
    """The page turns its own tabs, as after loading asteroids
    (AstPageControl.ActivePage := astprepare) and when opened at a page, so
    the window shows the page control's page rather than one of its own."""
    assert "AstPageControl.ActivePage := astprepare;" in CODE
    assert 'TabView(selection: model.choice("PageControl1"))' in LAYOUT
    assert 'switch model.index("ComPageControl")' in LAYOUT
    assert 'switch model.index("AstPageControl")' in LAYOUT


def test_messages_are_read_while_the_page_works() -> None:
    """Loading and downloading write to memos during the button's action;
    the window rereads the page twice a second while it shows."""
    for memo in ("MemoCom", "DelComMemo", "MemoMPC", "prepastmemo", "MemoSPK"):
        assert f'name: "{memo}"' in LAYOUT or f'messages: "{memo}"' in LAYOUT
    assert "refreshing: true" in BRIDGE
    assert "RunLoop.main.add(timer, forMode: .default)" in BRIDGE
    assert "refresh?.invalidate()" in BRIDGE


def test_spice_files_use_the_page_menu() -> None:
    """A file's Refresh and Delete are the page's menu items, which act on
    the file the menu last opened at, so the row opens it there first."""
    assert "CurrentSPKfile:=item.Caption;" in CODE
    for item in ("SPKrefresh", "SPKdelete"):
        assert f'model.popup(SpiceList.view, row)\n                model.press("{item}")' in (
            LAYOUT
        )
    for item in ("SPKRefreshAll", "SPKDeleteExpired"):
        assert f'MenuItemButton(model: model, name: "{item}")' in LAYOUT
    assert "View.OnContextPopup(View, Point(" in UNIT
    assert "TMenuItem(C).Click" in UNIT
    # The buttons are titled with the menu items' captions.
    assert "Result := TMenuItem(C).Caption" in UNIT


def test_bridge_reaches_the_new_controls() -> None:
    for selector in ("dayOf:", "setDay:of:", "popup:row:"):
        assert f"@objc({selector})" in BRIDGE
        assert f"message '{selector}'" in UNIT
    assert "TUpDown(C).Position := Value" in UNIT
    assert "C is TCustomFloatSpinEdit" in UNIT
    assert "Result := ListViewCell(TListView(C), Col, Row);" in UNIT


def test_ephemeris_order_applies_live() -> None:
    """Add, Delete, Default and the arrows change the ephemeris list's items,
    which Apply reads (ActivateJplEph); the live-settings fingerprint must
    include them or a change would wait for the window to close."""
    assert "JPL_DE[i] := StrToIntDef(ListBoxEph.Items[i - 1], 0);" in CODE
    assert "TCustomListBox(Control).Items.Text" in LIVE


def test_solar_system_window_uses_the_layout_on_macos_only() -> None:
    block = re.search(
        r"TLiveSettings\.Attach\(ConfigSolsys, ConfigSolsys\.Panel1, "
        r"ConfigSolsys\.Button2Click\);\n(.*?)\{\$endif\}",
        MAIN,
        re.S,
    )
    assert block
    assert "ShowNativeSetup(ConfigSolsys, ConfigSolsys.f_config_solsys1, 'solsys');" in (
        block.group(1)
    )
    assert 'case "solsys":' in BRIDGE


def test_swift_source_is_built_and_checked() -> None:
    assert "skychart/macos/SetupSolarSystem.swift" in BUILD
    assert "macos/SetupSolarSystem.swift" in MAKEFILE
    assert "skychart/macos/SetupSolarSystem.swift" in SUITE
