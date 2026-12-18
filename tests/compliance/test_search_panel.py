# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, Edit > Advanced search opens a native floating Find panel
(AdvancedSearch.swift, cu_search_panel, cu_search_source) instead of Celeste's
modal search window. The search window stays, hidden, and does the work; Linux
and upstream keep it as it is, and on macOS it is the fallback without the
Swift object."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
SEARCH = (ROOT / "skychart/pu_search.pas").read_text(encoding="latin-1")
PANEL = (ROOT / "skychart/cu_search_panel.pas").read_text(encoding="utf-8")
SOURCE = (ROOT / "skychart/cu_search_source.pas").read_text(encoding="utf-8")
SWIFT = (ROOT / "skychart/macos/AdvancedSearch.swift").read_text(encoding="utf-8")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")
DRIVER = (ROOT / "tests/vm-e2e/settings-driver.m").read_text(encoding="utf-8")
DETAIL = (ROOT / "skychart/pu_detail.pas").read_text(encoding="latin-1")
INFO = (ROOT / "skychart/pu_info.pas").read_text(encoding="latin-1")
TOOLBAR_SWIFT = (ROOT / "skychart/macos/WindowToolbar.swift").read_text(encoding="utf-8")
TOOLBAR = (ROOT / "skychart/cu_window_toolbar.pas").read_text(encoding="utf-8")


def _routine(text: str, name: str) -> str:
    body = text[text.index("\nimplementation") :]
    match = re.search(rf"\n(?:procedure|function) {re.escape(name)}\b.*?\nend;\n", body, re.S)
    assert match, name
    return match.group(0)


def _cocoa_only(text: str, needle: str) -> None:
    at = text.index(needle)
    block = text.rindex("{$ifdef LCLCocoa}", 0, at)
    assert "{$endif}" not in text[block:at], needle


def test_advanced_search_opens_the_panel_on_macos() -> None:
    """The panel comes before the modal loop, after the proxies and lists are
    set up as for the window."""
    for needle in (
        "cu_search_panel, cu_search_source,",
        "SearchPanel: TSearchPanel;",
        "FreeAndNil(SearchPanel);",
        "if ShowNativeSearch then",
    ):
        _cocoa_only(MAIN, needle)
    search = _routine(MAIN, "Tf_main.Search1Execute")
    assert search.index("f_search.HttpProxy := cfgm.ProxyHost;") < search.index("ShowNativeSearch")
    assert search.index("f_search.InitBody;") < search.index("ShowNativeSearch")
    assert search.index("ShowNativeSearch") < search.index("f_search.showmodal")
    show = _routine(MAIN, "Tf_main.ShowNativeSearch")
    assert "SearchPanel := CreateSearchPanel(SearchSource);" in show
    assert "Result := SearchPanel <> nil;" in show
    assert "if PanelClass = nil then\n    Exit;" in PANEL


def test_a_miss_is_said_in_the_panel() -> None:
    """The panel shows why an object was not found; the search window shows an
    alert and opens again."""
    find = _routine(MAIN, "Tf_main.NativeSearchFind")
    assert "ShowError" not in find
    assert "Result := Format(rsNotFoundMayb, [f_search.Num, ' ']);" in find
    # Object Info opens the details beside the panel, as FindInfo does.
    assert "identlabelClick(nil);" in find
    assert "r := SearchPanel.Bounds;" in find
    source = _routine(SOURCE, "TFormSearchSource.Find")
    assert "ShowMessage" not in source
    assert "FForm.GetSearchText;" in source
    assert "Exit(rsPleaseEnterA);" in source


def test_the_search_window_stays_and_does_the_work() -> None:
    """Upstream keeps its window; the only change is that GetSearchText, which
    turns the choice into the object to find, is public."""
    lfm = (ROOT / "skychart/pu_search.lfm").read_text(encoding="latin-1")
    for item in ("object RadioGroup1: TRadioGroup", "object NumPanel: TPanel", "btnFindInfo"):
        assert item in lfm
    public = SEARCH.index("  public\n    { Public declarations }")
    assert SEARCH.index("    procedure GetSearchText;") > public
    assert SEARCH.count("procedure GetSearchText;") == 1
    for control in (
        "FForm.RadioGroup1",
        "FForm.NebNameBox",
        "FForm.StarNameBox",
        "FForm.CometList",
        "FForm.AsteroidList",
        "FForm.PlanetBox",
        "FForm.ConstBox",
        "FForm.SPKbox",
        "FForm.btnCometFilterClick(nil);",
        "FForm.btnAstFilterClick(nil);",
        "FForm.ServerListChange(nil);",
        "FForm.RadioGroup2Click(nil);",
    ):
        assert control in SOURCE, control


def test_swift_find_panel() -> None:
    """A floating panel with a kind pop-up, a catalog pop-up in place of the
    keypad, a filtered list, and an online server and source; Find and Find
    Info on the left, unavailable with no object, and no Help button (macOS
    windows hide theirs)."""
    for needle in (
        "panel.isFloatingPanel = true",
        "panel.hidesOnDeactivate = true",
        "NSPopUpButton(frame: .zero, pullsDown: true)",
        "NSSearchField()",
        "NSSegmentedControl()",
        'findButton.keyEquivalent = "\\r"',
        'NSButton(title: "Object Info"',
        "infoButton.isEnabled = chosen != nil",
        "infoButton.leadingAnchor.constraint(equalTo: content.leadingAnchor",
        "spinner.usesThreadedAnimation = true",
        'setFrameAutosaveName("CelesteAdvancedSearch")',
    ):
        assert needle in SWIFT, needle
    assert "Help" not in SWIFT
    assert "keypad" not in SWIFT.lower()
    for selector in (
        "searchKindTitles",
        "searchKindOrder",
        "currentSearchKind",
        "styleForKind:",
        "catalogsForKind:",
        "namesForKind:filter:",
        "filterForKind:",
        "onlineServers",
        "onlineSources",
        "onlineServer",
        "onlineSource",
        "findKind:text:index:server:source:info:",
        "makeWithSource:",
        "showWithTitle:",
        "closePanel",
    ):
        assert selector in PANEL, selector
    # Exceptions must not unwind through the panel's Objective-C frames.
    find = PANEL[PANEL.index("function TSearchPanelTarget.findKind_text") :]
    find = find[: find.index("\nend;\n")]
    assert "except" in find


def test_built_linted_and_tested() -> None:
    assert "skychart/macos/AdvancedSearch.swift" in BUILD
    assert "macos/AdvancedSearch.swift" in MAKEFILE
    assert "skychart/macos/AdvancedSearch.swift" in SUITE
    assert "tests/notices/search-panel.pas" in SUITE
    assert 'grep -Ex "PASS: [0-9]+ search panel checks"' in SUITE
    assert "PASS: without the Swift object Celeste keeps its search window" in SUITE
    assert "CheckSearchPanel" in DRIVER


def test_object_details_window_on_macos() -> None:
    """The details window Object Info opens is Object Details on macOS, with
    buttons that say what they do and no Close button (the title bar closes
    it). Linux and upstream keep Details, Center Object, Neighbor and Close."""
    detail = (ROOT / "skychart/pu_detail.pas").read_text(encoding="latin-1")
    lang = _routine(detail, "Tf_detail.SetLang")
    # Its buttons sit in a bar along the bottom.
    _cocoa_only(_routine(detail, "Tf_detail.FormCreate"), "Panel1.Align := alBottom;")
    for needle in (
        "Caption := 'Object Details';",
        "Button1.Visible := False;",
        "Button2.Caption := 'Center on Object';",
        "Button3.Caption := 'View Neighbor';",
    ):
        _cocoa_only(lang, needle)
    assert lang.index("Caption := rsDetails;") < lang.index("'Object Details'")
    assert "Button1.Caption := rsClose;" in lang


def test_neighbor_information_on_macos() -> None:
    """View Neighbor lists the objects around one in the information window:
    on macOS it is titled Neighbor Information, without its bottom bar (Close;
    Help buttons are hidden on macOS). Other lists and pages keep Information
    and their bar, even when the window is still open."""
    neighbor = _routine(MAIN, "Tf_main.NeighborObj")
    assert neighbor.index("ListingNeighbors := True;") < neighbor.index("ListRaDec(")
    assert "finally\n            ListingNeighbors := False;" in neighbor
    listing = _routine(MAIN, "Tf_main.ListInfo")
    for needle in (
        "if ListingNeighbors then",
        "f_info.Caption := 'Neighbor Information';",
        "f_info.Panel1.Visible := False;",
    ):
        _cocoa_only(listing, needle)
    # After Show, whose FormShow shows the bar again.
    assert listing.index("f_info.Show;") < listing.index("f_info.Panel1.Visible := False;")
    page = _routine(INFO, "Tf_info.setpage")
    _cocoa_only(page, "Caption := rsInfo;")
    _cocoa_only(page, "Panel1.Visible := n <> 2;")


def test_find_keys_on_macos() -> None:
    """Command-F (Edit > Find) puts the cursor in the toolbar's search field,
    and Shift-Command-F opens Advanced search. They are Command keys whatever
    the shortcuts setting: Control-F changes a chart's saturation."""
    for needle in (
        "MenuFindSearch.ShortCut := Menus.ShortCut(VK_F, [ssMeta]);",
        "Search1.ShortCut := Menus.ShortCut(VK_F, [ssMeta, ssShift]);",
        "SubEdit.Insert(MenuSearch.MenuIndex, MenuFindSearch);",
    ):
        _cocoa_only(MAIN, needle)
    lfm = (ROOT / "skychart/pu_main.lfm").read_text(encoding="latin-1")
    search = lfm[lfm.index("object Search1: TAction") :]
    assert "ShortCut" not in search[: search.index("end")]
    find = _routine(MAIN, "Tf_main.FindSearchClick")
    assert find.index("NativeToolbar.FocusSearch(") < find.index("quicksearch.SetFocus;")
    assert find.index("quicksearch.SetFocus;") < find.index("Search1.Execute;")
    assert "@objc(focusSearchIn:)" in TOOLBAR_SWIFT
    assert 'NSToolbarItem.Identifier("control.search")' in TOOLBAR_SWIFT
    assert "message 'focusSearchIn:'" in TOOLBAR
    assert "CheckFindKeys" in DRIVER
    assert "CheckNeighborWindow" in DRIVER
