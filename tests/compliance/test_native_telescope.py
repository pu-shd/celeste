# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, Setup > General's page (fu_config_system) is laid out with
SwiftUI as two windows: Telescope Settings and SAMP Settings. Its other pages
moved to Settings, and its General page, left empty, is hidden. These checks
keep the layout and the page in step and keep the change out of Linux and
upstream."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupTelescope.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/fu_config_system.lfm").read_text(encoding="latin-1")
CODE = (ROOT / "skychart/fu_config_system.pas").read_text(encoding="latin-1")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

OBJECTS = set(re.findall(r"^\s*object (\w+): T\w+", PAGE, re.M))


def page_controls(page: str, kinds: str) -> set[str]:
    """Controls of the given kinds on one tab of the page."""
    start = PAGE.index(f"object {page}: TTabSheet")
    following = re.search(r"\n      object Page\d: TTabSheet", PAGE[start + 1 :])
    end = start + 1 + following.start() if following else len(PAGE)
    return set(re.findall(rf"^\s*object (\w+): (?:{kinds})\b", PAGE[start:end], re.M))


def test_every_control_the_layout_names_is_on_the_page() -> None:
    names = set(re.findall(r'"([A-Za-z]\w*)"', LAYOUT))
    assert len(names) >= 40
    assert names - OBJECTS == set()


def test_every_telescope_and_samp_setting_is_shown() -> None:
    """Hiding the page must not hide a setting."""
    kinds = r"TCheckBox|TRadioGroup|TFloatEdit|TFloatSpinEdit"
    names = set(re.findall(r'"([A-Za-z]\w*)"', LAYOUT))
    telescope = page_controls("Page2", kinds)
    samp = page_controls("Page5", kinds)
    assert len(telescope) == 18
    assert len(samp) == 9
    assert (telescope | samp) - names == set()


def test_window_shows_the_page_it_is_opened_at() -> None:
    """SAMP setup opens the page at Page5, index 4; every other way in is the
    telescope page."""
    assert "private let sampPage = 4" in LAYOUT
    assert 'model.index("PageControl1") == sampPage' in LAYOUT
    assert "SetupSystemPage(4);" in MAIN
    start = MAIN.index("procedure Tf_main.SetupSystemPage(page: integer);")
    body = MAIN[start : MAIN.index("\nend;", start)]
    titles = re.search(r"\{\$ifdef LCLCocoa\}\n  // The SwiftUI window(.*?)\{\$endif\}", body, re.S)
    assert titles
    block = titles.group(1)
    assert "if NativeSetupLinked then" in block
    assert "page := 1;" in block
    assert "ConfigSystem.Caption := rsSAMPSettings" in block
    assert "ConfigSystem.Caption := rsTelescopeSettings;" in block
    assert body.index("ConfigSystem.Caption := rsTelescopeSettings;") < body.index(
        "PageControl1.PageIndex := page;"
    )


def test_both_ways_to_make_the_window_use_the_layout_on_macos_only() -> None:
    call = "ShowNativeSetup(ConfigSystem, ConfigSystem.f_config_system1, 'telescope');"
    assert MAIN.count(call) == 2
    for match in re.finditer(re.escape(call), MAIN):
        block = MAIN.rindex("{$ifdef LCLCocoa}", 0, match.start())
        assert "{$endif}" not in MAIN[block : match.start()]
    assert re.search(r'case "telescope":\n[^\n]*TelescopeSetup\(model: model\)', BRIDGE)


def test_windows_are_named_in_mac_title_case() -> None:
    assert "rsTelescopeSettings = 'Telescope Settings';" in UNIT
    assert "rsSAMPSettings = 'SAMP Settings';" in UNIT
    assert "TelescopeSetup.Caption := accel + rsTelescopeSettings + Ellipsis;" in MAIN
    assert "MenuSAMPSetup.Caption := rsSAMPSettings + Ellipsis;" in MAIN


def test_the_empty_general_page_is_hidden_on_macos() -> None:
    """Every group on the General page moved to Settings on macOS, which left
    only its heading."""
    init = re.search(r"procedure Tf_config_system\.Init;.*?\nend;", CODE, re.S)
    assert init
    darwin = re.search(r"\{\$ifdef darwin\}(.*?)\{\$endif\}", init.group(0), re.S)
    assert darwin
    hidden = darwin.group(1)
    assert "Page3.TabVisible := False;" in hidden
    for group in ("SqliteBox", "GroupBox1", "GroupBoxDir", "GroupBox2", "GroupBox4"):
        assert f"{group}.Visible := False;" in hidden, group
    # GroupBoxLinux, the page's last group, is hidden for darwin just above.
    assert "{$if defined(mswindows) or defined(darwin)}\n  GroupBoxLinux.Visible := False;" in (
        init.group(0)
    )
    assert "PageControl1.ActivePage := Page2;" in hidden
    general = page_controls("Page3", r"TGroupBox|TPanel")
    assert general == {
        "SqliteBox",
        "GroupBoxDir",
        "GroupBox1",
        "GroupBoxLinux",
        "GroupBox2",
        "Panel3",
        "GroupBox4",
    }


def test_swift_source_is_built_and_checked() -> None:
    assert "skychart/macos/SetupTelescope.swift" in BUILD
    assert "macos/SetupTelescope.swift" in MAKEFILE
    assert "skychart/macos/SetupTelescope.swift" in SUITE
