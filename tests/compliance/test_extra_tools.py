# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS the object, left and right bars are called Extra Tools and get a
native customization sheet (cu_extra_tools, ExtraTools.swift). The Lazarus bars,
the Toolbar Editor and the saved bar layout stay, so Linux and upstream keep
them; the sheet saves through the editor's lines, as the native toolbar does."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_extra_tools.pas").read_text(encoding="utf-8")
SWIFT = (ROOT / "skychart/macos/ExtraTools.swift").read_text(encoding="utf-8")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")
DRIVER = (ROOT / "tests/vm-e2e/settings-driver.m").read_text(encoding="utf-8")


def _routine(text: str, name: str) -> str:
    body = text[text.index("\nimplementation") :]
    match = re.search(rf"\n(?:procedure|function) {re.escape(name)}\b.*?\nend;\n", body, re.S)
    assert match, name
    return match.group(0)


def _cocoa_only(text: str, needle: str) -> None:
    at = text.index(needle)
    block = text.rindex("{$ifdef LCLCocoa}", 0, at)
    assert "{$endif}" not in text[block:at], needle


def test_macos_names_and_menus_are_cocoa_only() -> None:
    for needle in (
        "cu_extra_tools,",
        "ExtraTools: TExtraToolsCustomizer;",
        "MenuCustomize := TMenuItem.Create(Self);",
        "PopupToolbar1.OnClick := PopupCustomizeClick;",
        "ToolBarLeft.OnMouseUp := ExtraBarMouseUp;",
        "SetMacBarNames;\n  {$endif}\n  // Menu accelerator",
        "SetPopupCustomize(TControl(Sender));",
        "ThinMacMainBar(configmainbar);",
        "FreeAndNil(ExtraTools);",
    ):
        _cocoa_only(MAIN, needle)
    names = _routine(MAIN, "Tf_main.SetMacBarNames")
    for caption in ("'Extra Tools: Top'", "'Extra Tools: Left'", "'Extra Tools: Right'"):
        assert caption in names
    # View > Customize holds both sheets.
    assert "SubView.Insert(SubToolBar.MenuIndex + 1, MenuCustomize);" in MAIN
    assert "'Extra Tools' + Ellipsis" in MAIN
    assert "'Customize Extra Tools' + Ellipsis" in MAIN


def test_the_lazarus_bars_and_editor_stay() -> None:
    """Upstream and Linux keep the Toolbar Editor; on macOS it stays in the menu
    and is the fallback without the Swift object."""
    assert "object MenuEditToolbar2: TMenuItem" in (ROOT / "skychart/pu_main.lfm").read_text(
        encoding="latin-1"
    )
    assert "EditToolBar(Bar + 1);" in _routine(MAIN, "Tf_main.OpenExtraTools")
    assert "MenuEditToolbarClick(Sender);" in _routine(MAIN, "Tf_main.PopupCustomizeClick")


def test_done_saves_through_the_toolbar_editor() -> None:
    """The sheet must save the editor's lines and lay out every bar as the
    editor's OK does, or skychart.ini and the bars would disagree."""
    apply = _routine(MAIN, "Tf_main.ExtraToolsApply")
    assert apply.index("configleftbar.Assign(Left);") < apply.index(
        "f_edittoolbar.ActivateToolbar;"
    )
    bars = ("configmainbar", "configobjectbar", "configleftbar", "configrightbar")
    for index, bar in enumerate(bars):
        assert f"f_edittoolbar.LoadToolbar({index}, {bar});" in apply, bar
    assert "ViewToolsBar(False);" in apply
    # Nothing changes before Done.
    assert "actions.apply(result)" in _routine_swift("done")


def _routine_swift(name: str) -> str:
    match = re.search(rf"@objc func {name}\(\).*?\n    }}\n", SWIFT, re.S)
    assert match, name
    return match.group(0)


def test_items_follow_the_toolbar_editor_rules() -> None:
    """The editor puts an item in one bar only; dividers repeat."""
    assert "elsewhere.contains(name) || bars.contains { $0.contains(name) }" in SWIFT
    assert "name == Self.dividerName\n            || !(" in SWIFT
    catalog = _routine(MAIN, "Tf_main.OpenExtraTools")
    assert "[99, 102, 103, 104, 32]" in catalog
    assert "[MagPanel, Search, Step, TimeUnit, ToolBarFOV]" in catalog
    assert "[configobjectbar, configleftbar, configrightbar]" in catalog


def test_macos_default_toolbar_leaves_out_file_commands() -> None:
    """The File menu and its shortcuts cover new chart, open, save and print, so
    the macOS default toolbar leaves them out; existing layouts keep them."""
    assert "('FileNew1', 'FileOpen1', 'FileSaveAs1', 'Print1')" in UNIT
    catalog = _routine(MAIN, "Tf_main.SetNativeToolbarCatalog")
    assert "standardmainbar[i]" in catalog and "ThinMacMainBar(Defaults);" in catalog
    assert "ThinMacMainBar(configmainbar);" in _routine(MAIN, "Tf_main.SelectLayout")


def test_swift_source_is_built_linted_and_tested() -> None:
    assert "skychart/macos/ExtraTools.swift" in BUILD
    assert "macos/ExtraTools.swift" in MAKEFILE
    assert "skychart/macos/ExtraTools.swift" in SUITE
    assert "tests/notices/extra-tools.pas" in SUITE
    assert 'grep -Ex "PASS: [0-9]+ extra tools checks"' in SUITE
    for check in (
        "extra_tools.opens",
        "extra_tools.palette",
        "extra_tools.applied",
        "extra_tools.saved",
    ):
        assert f'@"{check}"' in DRIVER, check
