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
