# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS the main bar is a native window toolbar (cu_window_toolbar,
WindowToolbar.swift). The Lazarus bar, the Toolbar Editor and the saved bar
layout stay, so Linux and upstream keep them; the native toolbar follows the
Lazarus bar and runs its actions through the Lazarus buttons."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_window_toolbar.pas").read_text(encoding="utf-8")
SWIFT = (ROOT / "skychart/macos/WindowToolbar.swift").read_text(encoding="utf-8")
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


def test_main_form_hooks_are_macos_only() -> None:
    for needle in (
        "cu_window_toolbar,",
        "NativeToolbar: TNativeMainToolbar;",
        "procedure SyncNativeToolbar;",
        "FreeAndNil(NativeToolbar);",
    ):
        _cocoa_only(MAIN, needle)
    view = _routine(MAIN, "Tf_main.ViewTopPanel")
    # The toolbar syncs before the top panel adds up its bars' heights.
    assert view.index("SyncNativeToolbar;") < view.index("PanelToolBarMain.Height")
    assert "NativeToolbar.Active" in view
    tab = _routine(MAIN, "Tf_main.HostChartInTab")
    assert tab.index("AdoptChartWindow(form, beside);") < tab.index("SyncNativeToolbar;")


def test_the_lazarus_bar_and_editor_stay() -> None:
    assert "f_edittoolbar.ActivateToolbar;" in MAIN
    assert "object ToolBarMain: TCelesteToolBar" in (ROOT / "skychart/pu_main.lfm").read_text(
        encoding="latin-1"
    )
    # The bar waits in a hidden container instead of being hidden, so the saved
    # ViewMainBar setting keeps meaning what the user chose.
    assert "FPanel.Parent := FParking;" in UNIT
    assert "PanelToolBarMain.Visible" in _routine(MAIN, "Tf_main.SyncNativeToolbar")


def test_buttons_go_through_the_lazarus_button() -> None:
    perform = _routine(UNIT, "TNativeMainToolbar.Perform")
    assert perform.index("OnMouseDown") < perform.index("Action.Execute")
    assert "mbRight" in _routine(UNIT, "TNativeMainToolbar.ShowMenu")


def test_customize_toolbar_saves_through_the_toolbar_editor() -> None:
    """Customize Toolbar edits the main bar's Toolbar Editor lines, so the
    customization is saved in skychart.ini with the rest of the configuration and
    the Linux editor and layouts keep working. Saving it in the app's defaults
    instead would let the two disagree."""
    assert "toolbar.allowsUserCustomization = !catalog.isEmpty" in SWIFT
    assert "toolbar.autosavesConfiguration = false" in SWIFT
    assert "allowsDisplayModeCustomization = false" in SWIFT
    customized = _routine(MAIN, "Tf_main.NativeToolbarCustomized")
    assert customized.index("configmainbar.Assign(Lines);") < customized.index(
        "f_edittoolbar.ActivateToolbar;"
    )
    bars = ("configmainbar", "configobjectbar", "configleftbar", "configrightbar")
    for index, bar in enumerate(bars):
        assert f"f_edittoolbar.LoadToolbar({index}, {bar});" in customized, bar
    catalog = _routine(MAIN, "Tf_main.SetNativeToolbarCatalog")
    assert "standardmainbar[i]" in catalog
    # The same action lists and control icons as the Toolbar Editor (InitToolBar).
    assert "[102, 103, 104, 99]" in catalog
    for needle in (
        "MenuCustomizeToolbar := TMenuItem.Create(Self);",
        "NativeCatalogSet := False;",
    ):
        _cocoa_only(MAIN, needle)
    # A customization always sends the Lazarus bar back, so both agree.
    assert "FSignature := '';" in _routine(UNIT, "TNativeMainToolbar.Customized")


def test_swift_source_is_built_linted_and_tested() -> None:
    assert "skychart/macos/WindowToolbar.swift" in BUILD
    assert "macos/WindowToolbar.swift" in MAKEFILE
    assert "skychart/macos/WindowToolbar.swift" in SUITE
    assert "tests/notices/window-toolbar.pas" in SUITE
    assert 'grep -Ex "PASS: [0-9]+ window toolbar checks"' in SUITE
    assert 'grep -Fx "PASS: without the Swift object the main bar stays a Lazarus bar"' in SUITE
    for check in (
        "toolbar.native",
        "toolbar.default_items",
        "toolbar.click_toggles",
        "toolbar.customize_menu",
        "toolbar.palette_opens",
        "toolbar.palette_default_set",
        "toolbar.customized",
        "toolbar.customize_saved",
    ):
        assert f'@"{check}"' in DRIVER, check


def test_magnitude_images_get_their_bar_icons() -> None:
    """The standard layout has the magnitude panel; without icon indexes its
    native buttons would be blank, and without image panel support the whole
    main bar would fall back to the Lazarus bar."""
    sync = _routine(MAIN, "Tf_main.SyncNativeToolbar")
    for name, index in (
        ("ButtonMoreStar", 52),
        ("ButtonLessStar", 53),
        ("ButtonMoreNeb", 54),
        ("ButtonLessNeb", 55),
    ):
        assert f"Ilist.GetBitmap({index}, btn);\n    {name}.Picture.Assign(btn);" in MAIN
        assert f"ImageIcons.Values[{name}.Name] := '{index}';" in sync
    assert "Image.OnClick(Image);" in _routine(UNIT, "TNativeMainToolbar.Perform")


def test_customize_toolbar_done_stays_clickable() -> None:
    """Regression: with over a hundred items, Customize Toolbar's sheet ran out of
    height and AppKit squeezed the Done row to nothing, so clicking Done missed
    it. Each chart window's sheet now scrolls its item palette instead
    (ToolbarPalette.swift; the VM end-to-end run clicks Done with the mouse)."""
    palette = (ROOT / "skychart/macos/ToolbarPalette.swift").read_text(encoding="utf-8")
    assert "NSWindow.willBeginSheetNotification" in SWIFT
    assert "ToolbarPalette.fit(sheet)" in SWIFT
    assert "scroll.documentView = palette" in palette
    assert "row.setContentCompressionResistancePriority(.required, for: .vertical)" in palette
    assert "skychart/macos/ToolbarPalette.swift" in BUILD
    assert "macos/ToolbarPalette.swift" in MAKEFILE
    assert "skychart/macos/ToolbarPalette.swift" in SUITE
