# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Charts are macOS window tabs.

New Chart opens a chart at once, without asking for a name. On macOS each chart
is a window in one system tab group (cu_chart_tabs, ChartTabs.swift), so the tab
bar replaces the Lazarus tab strip, the corner close button and the double arrow
that floated charts; Window > Cascade, Tile and Maximize go with that mode.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
SWIFT = (ROOT / "skychart/macos/ChartTabs.swift").read_text(encoding="utf-8")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")


def procedure(name: str) -> str:
    match = re.search(
        rf"^(?:procedure|function) Tf_main\.{name}\b.*?^end;$", MAIN, flags=re.M | re.S
    )
    assert match, name
    return match.group(0)


def test_new_chart_opens_without_asking_for_a_name() -> None:
    """Regression: New Chart asked for a name first; it now opens Chart_N at once."""
    body = procedure("FileNew1Execute")
    assert "InputQuery" not in body
    assert "GetUniqueName(rsChart_, True)" in body
    assert body.index("CreateChild(") < body.index("SelectChart(cname)")


def test_macos_hides_the_floating_chart_arrangements() -> None:
    match = re.search(
        r"OnGeneralSettingsChange := GeneralSettingsChange;.*?\{\$endif\}", MAIN, re.S
    )
    assert match
    for action in ("Cascade1", "TileHorizontal1", "TileVertical1", "Maximize"):
        assert f"{action}.Visible := False;" in match.group(0)


def test_macos_charts_always_fill_their_window_without_corner_buttons() -> None:
    body = procedure("MultiFrame1Maximize")
    cocoa = body[body.index("{$ifdef LCLCocoa}") : body.index("{$endif}")]
    assert "MultiFrame1.Maximized := True;" in cocoa
    assert "ChildControl.Visible := False;" in cocoa
    assert "TabControl1.Visible := False;" in cocoa
    # the old behaviour stays for other platforms after the Cocoa block
    assert "ChildControl.Visible := MultiFrame1.Maximized;" in body


def test_each_chart_gets_a_tab_and_closing_the_tab_closes_the_chart() -> None:
    create = procedure("MultiFrame1CreateChild")
    assert "HostChartInTab(TChildFrame(Sender));" in create
    host = procedure("HostChartInTab")
    assert "AdoptChartWindow(form, beside);" in host
    assert "form.OnCloseQuery := ChartTabCloseQuery;" in host
    close = procedure("ChartTabCloseQuery")
    assert "cp.Close;" in close and "CanClose := False;" in close
    delete = procedure("MultiFrame1DeleteChild")
    # the chart frame and the shared toolbars leave the window before it goes
    assert delete.index("MoveChromeTo(Self)") < delete.index("form.Release;")
    assert delete.index("TChildFrame(Sender).Parent := MultiFrame1;") < delete.index(
        "form.Release;"
    )


def test_the_plus_button_opens_a_new_chart() -> None:
    assert "SetChartTabRequest(NewChartTab);" in procedure("EnableChartTabs")
    assert "FileNew1Execute(nil);" in procedure("NewChartTab")
    assert "#selector(NSResponder.newWindowForTab(_:))" in SWIFT


def test_chart_tabs_are_built_into_the_swift_object() -> None:
    assert "skychart/macos/ChartTabs.swift" in BUILD
    assert "macos/ChartTabs.swift" in MAKEFILE


def test_toolbars_follow_the_active_chart_without_window_activation() -> None:
    """Regression: a chart opened while Celeste was in the background had no
    toolbars, because they only moved when its window activated."""
    body = procedure("MultiFrame1ActiveChildChange")
    assert body.index("MoveChromeTo(ChartTabForm(") < body.index("SelectChartWindow(")


def test_saved_window_size_keeps_the_tab_bar_height() -> None:
    """Regression: the hidden main window copied a tab's LCL bounds, which
    exclude the tab bar, so the saved window lost the bar's height at every
    launch. The main window now takes the tab's whole frame."""
    body = procedure("SyncMainBounds")
    assert "MatchWindowFrame(Self, form)" in body
    assert "BoundsRect" not in body


def test_closing_a_background_tab_keeps_the_current_tab() -> None:
    """Regression: closing a background chart tab jumped to the last chart,
    because the multiframe always selects its last child after a close."""
    delete = procedure("MultiFrame1DeleteChild")
    assert "QueueAsyncCall(ReattachChrome, PtrInt(MultiFrame1.ActiveChild))" in delete
    reattach = procedure("ReattachChrome")
    assert "SetActiveChild(i)" in reattach


def test_a_new_chart_tab_gets_the_toolbars() -> None:
    """Regression: a new chart tab had no toolbars. The multiframe makes the new
    chart active before it creates it, so no active-chart change followed to
    move the toolbars to the new tab."""
    body = procedure("HostChartInTab")
    assert body.index("AdoptChartWindow(form, beside)") < body.index("MoveChromeTo(form)")
    assert "cp = MultiFrame1.ActiveChild" in body


def cocoa_block(body: str) -> str:
    start = body.index("{$ifdef LCLCocoa}")
    return body[start : body.index("{$endif}", start)]


def test_switching_tabs_keeps_each_chart_size() -> None:
    """Regression: the toolbars left one chart window for another on every tab
    switch, so both charts resized and redrew. Each redraw added an undo step,
    and the hidden chart could write its object to the status bar. The chart
    left behind now keeps its size (MoveChartChrome, checked natively)."""
    body = procedure("MoveChromeTo")
    assert "MoveChartChrome([PanelTop, PanelBottom, PanelLeft, PanelRight, ScriptPanel," in body
    assert "ChartFrameOf(TCustomForm(PanelTop.Parent))" in body
    assert ".Parent := Host" not in body


def test_tab_title_follows_the_chart_position() -> None:
    """Regression: with the position shown in the title, only the hidden main
    window's title followed the chart; the tab kept the position it had when
    it was selected."""
    body = procedure("SetTitleMessage")
    assert "SyncChartTabTitles;" in cocoa_block(body)


def test_keys_typed_in_a_chart_tab_reach_the_chart() -> None:
    """Regression: chart keys (arrows, Page Up and Down, the FOV numbers) went
    through the main window's key preview, and the main window is hidden in tab
    mode, so they no longer moved the chart."""
    host = procedure("HostChartInTab")
    assert "WireChartKeys(form, ChartTabKeyDown);" in host
    keys = procedure("ChartTabKeyDown")
    assert "ChartWindowEditingText(TCustomForm(Sender))" in keys
    assert "HandleChartKey(" in keys
    assert "HandleChartKey(" in procedure("FormKeyDown")
    assert "CKeyDown(Key, Shift)" in procedure("HandleChartKey")


def test_selecting_a_tab_focuses_its_chart() -> None:
    """Regression: selecting a chart tab left keyboard focus where it was;
    selecting a chart has always focused it (SelectChart)."""
    body = procedure("ChartTabActivate")
    focus = body.index("cp.SetFocus")
    assert body.index("SetActiveChild(cp.Tag)") < focus


def test_charts_save_in_tab_order() -> None:
    """Regression: charts were saved in the order they were opened, so tabs
    dragged into another order came back in the old order at the next launch."""
    body = procedure("SaveDefault")
    assert "OrderPagesByTabs;" in cocoa_block(body)
    assert "ChartTabPosition(" in procedure("OrderPagesByTabs")


def test_full_screen_uses_the_visible_chart_window() -> None:
    """Regression: View > Full Screen maximized the main window, which is
    hidden while charts are tabs."""
    match = re.search(
        r"\{\$else\}\s*\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", procedure_unix_fullscreen(), re.S
    )
    assert match
    assert "ChartTabForm(MultiFrame1.ActiveChild)" in match.group(1)


def procedure_unix_fullscreen() -> str:
    start = MAIN.index("{$ifdef unix}\nprocedure Tf_main.ViewFullScreenExecute")
    return MAIN[start : MAIN.index("\nend;", start)]


def test_toolbars_refit_when_a_chart_window_resizes() -> None:
    """Regression: toolbars wrapped their buttons only when the main window
    resized, and the main window is hidden while charts are tabs."""
    assert "form.OnResize := ChartTabResize;" in procedure("HostChartInTab")
    body = procedure("ChartTabResize")
    assert "PanelTop.Parent = Sender" in body
    assert "FormResize(" in body


def test_window_menu_follows_safari_on_macos() -> None:
    """Charts in tabs get Safari's Window menu (ChartTabs.swift, checked
    natively): Minimize, Zoom, AppKit's Fill, Center, Move & Resize and Full
    Screen Tile, the tab commands, Arrange Tabs By and Bring All to Front."""
    enable = procedure("EnableChartTabs")
    assert "InstallChartWindowMenu(SubWindow);" in enable
    assert enable.index("InstallChartWindowMenu(SubWindow);") < enable.index("HostChartInTab(")
    # Lazarus may set the main menu again when a chart window activates.
    activate = procedure("ChartTabActivate")
    assert activate.index("SetMainMenu(") < activate.index("InstallChartWindowMenu(SubWindow);")
    for owner, selector in (
        ("NSWindow", "performMiniaturize"),
        ("NSWindow", "performZoom"),
        ("NSWindow", "selectPreviousTab"),
        ("NSWindow", "selectNextTab"),
        ("NSWindow", "moveTabToNewWindow"),
        ("NSWindow", "mergeAllWindows"),
        ("NSApplication", "arrangeInFront"),
    ):
        assert f"#selector({owner}.{selector}(_:))" in SWIFT
    assert '"Arrange Tabs By"' in SWIFT and '"Opening Order"' in SWIFT


def test_show_next_tab_replaces_next_chart() -> None:
    """Next chart cycled charts in opening order with Control-Tab; Show Next Tab
    follows the tab bar and takes Control-Tab, and macOS lists the chart
    windows, so the Lazarus chart list stays out of the Window menu."""
    enable = procedure("EnableChartTabs")
    assert "MenuNextChild.ShortCut := 0;" in enable
    assert "MenuNextChild.Visible := False;" in enable
    shortcuts = procedure("ApplyKeyboardShortcuts")
    assert shortcuts.index("OriginalShortCuts.Count - 1") < shortcuts.index(
        "MenuNextChild.ShortCut := 0;"
    )
    assert re.search(
        r"if not ChartTabsAvailable then\s*\{\$endif\}\s*"
        r"MultiFrame1\.WindowList := SubWindow;",
        MAIN,
    )


def test_window_commands_appear_once_however_often_tabs_switch() -> None:
    """Every tab switch installs the Window menu again. Making the same menu
    NSApp.windowsMenu again had AppKit add Fill, Center, Move & Resize, Full
    Screen Tile and Arrange in Front once more, a copy per tab, so the menu is
    only assigned when it is not already the Window menu."""
    assert "if NSApp.windowsMenu !== menu {" in SWIFT
    assert SWIFT.count("NSApp.windowsMenu = menu") == 1


def test_proxy_icon_stands_for_the_chart_file() -> None:
    """Regression: Lazarus made the app bundle every window's proxy icon, so
    dragging a chart's title icon moved Celeste itself. A chart window's proxy
    now stands for the file the chart was opened from or saved to, and other
    windows have none (cu_chart_tabs, checked natively)."""
    unit = (ROOT / "skychart/cu_chart_tabs.pas").read_text(encoding="utf-8")
    assert "CocoaConfigGlobal.useIcon := True;" in unit
    assert "SetChartWindowFile(form, ChartFile(MultiFrame1.Childs[i]));" in procedure(
        "SyncChartTabTitles"
    )
    assert "RememberChartFile(MultiFrame1.ActiveChild, fn);" in cocoa_block(procedure("SaveChart"))
    assert "RememberChartFile(MultiFrame1.ActiveChild, fn);" in cocoa_block(procedure("OpenChart"))
    deleting = procedure("MultiFrame1DeleteChild")
    assert "{$ifdef LCLCocoa}\n  RememberChartFile(TChildFrame(Sender), '');" in deleting


def test_closing_a_chart_asks_to_save_it() -> None:
    """QA: closing a chart tab, by its close button, its window or Command-W,
    lost the chart. ConfirmChartClose asks first, unless Settings turns the
    prompt off; closing the last chart quits and saves as before."""
    assert "else if ConfirmChartClose(cp) then\n    cp.Close;" in procedure("ChartTabCloseQuery")
    close = procedure("BtnCloseChildClick")
    assert (
        "{$ifdef LCLCocoa}\n    if not ConfirmChartClose(MultiFrame1.ActiveChild) then\n"
        "      exit;\n    {$endif}\n    MultiFrame1.ActiveChild.Close;"
    ) in close
    confirm = procedure("ConfirmChartClose")
    assert "not PromptSaveOnChartClose or (MultiFrame1.ChildCount <= 1)" in confirm
    assert "case AskToSaveChart(cp.Caption) of" in confirm
    assert "if not Savedialog.Execute then\n          exit(False);" in confirm
    assert "SaveChartConfig(SafeUTF8ToSys(fn), cp, True);" in confirm


def test_macos_hides_menus_other_commands_cover() -> None:
    """QA: View > Full Screen (F11), Edit > Edit label, Setup > Edit tool bar and
    Setup > Reset language repeat commands macOS Celeste offers elsewhere. They
    are hidden, not removed, so Linux keeps them and the actions remain."""
    block = MAIN[MAIN.index("MenuGeneralConfig.Visible := False;") :]
    block = block[: block.index("{$endif}")]
    for item in ("MenuFullScreen", "MenuEditLabels", "MenuEditToolbar", "MenuResetLanguage"):
        assert f"{item}.Visible := False;" in block
    assert not re.search(r"\b(ViewFullScreen|EditLabels)\.Visible", MAIN)
