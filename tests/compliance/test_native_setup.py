# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Setup > Date / time is laid out with SwiftUI on macOS. The Lazarus page
stays, hidden, and does the work; the SwiftUI view names its controls. These
checks keep the two in step and keep the change out of Linux and upstream."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupDateTime.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/fu_config_time.lfm").read_text(encoding="latin-1")
CALENDAR = (ROOT / "skychart/cu_setup_calendar.pas").read_text(encoding="utf-8")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

# Arguments that name a control of the page: name: "X", arrows: "X", or a
# model call with the name first.
NAMES = re.compile(
    r'(?:name|arrows): "(\w+)"'
    r'|model\.(?:label|text|press|shown|enabled|items|index)\("(\w+)"'
    r'|controls\.(?:minimum|maximum)\(of: "(\w+)"'
    r'|model\.position\("(\w+)"'
)


def _layout_names() -> set[str]:
    return {next(group for group in match if group) for match in NAMES.findall(LAYOUT)}


def test_every_control_the_layout_names_is_on_the_page() -> None:
    """A renamed or removed Lazarus control would leave a blank row: the
    bridge reads unknown names as empty instead of failing."""
    names = _layout_names()
    assert len(names) >= 60
    objects = set(re.findall(r"^\s*object (\w+): T\w+", PAGE, re.M))
    # The calendar's field and captions, which cu_setup_calendar adds.
    added = set(re.findall(r"Name := '(\w+)';", CALENDAR))
    added |= set(re.findall(r"AddLabel\(Page, '(\w+)'", CALENDAR))
    assert {"CalGraphHeight", "CalendarTab", "CalendarGroup", "CalendarHeightLabel"} <= added
    assert names - objects - added == set()


def test_date_time_window_uses_the_layout_on_macos_only() -> None:
    block = re.search(
        r"TLiveSettings\.Attach\(ConfigTime, ConfigTime\.Panel1, ConfigTime\.Button2Click\);\n"
        r"(.*?)\{\$endif\}",
        MAIN,
        re.S,
    )
    assert (
        block
        and "if ShowNativeSetup(ConfigTime, ConfigTime.f_config_time1, 'datetime',\n"
        "      rsDateTimeAndCalendar) <> nil then"
        in block.group(1)
    )
    assert (
        "cu_live_settings, cu_native_setup, cu_setup_calendar, cu_telescope_autoconnect, "
        "cu_telescope_menu, cu_server_window, cu_planet_info_native, "
        "cocoawsservice,{$endif}" in MAIN
    )
    assert 'case "datetime":' in BRIDGE


def test_handlers_run_for_setters_that_run_none() -> None:
    """Pop-ups, check groups and check lists run no handler
    when set from code; the page's rules only run if the bridge calls it."""
    assert "TComboBox(C).OnChange(C);" in UNIT
    # A radio group runs OnClick itself; calling it too would run it twice.
    assert "TRadioGroup(C).OnClick(C);" not in UNIT
    assert "TCheckGroup(C).OnItemClick(C, Item);" in UNIT
    assert "TCheckListBox(C).OnItemClick(C, Item);" in UNIT


def test_swift_sources_are_built_and_checked() -> None:
    for source in ("NativeSetup.swift", "SetupDateTime.swift"):
        assert f"skychart/macos/{source}" in BUILD
        assert f"macos/{source}" in MAKEFILE
        assert f"skychart/macos/{source}" in SUITE
    assert '"$binary_root/native-setup" | grep -Ex "PASS: [0-9]+ native setup checks"' in SUITE


def test_fields_commit_when_editing_ends() -> None:
    """Typing goes to the page when editing ends, not at each key: each
    change redraws the chart, and a partial year would jump the date."""
    assert "onCommit: { model.commitDraft(name) }" in BRIDGE
    assert "if !editing { model.commitDraft(name) }" in BRIDGE


def test_view_is_put_in_the_window_each_time_it_shows() -> None:
    """Showing the form modally gave it a new Cocoa window, so a view added
    once, when the form was made, was lost and the window opened blank."""
    show = re.search(r"procedure TNativeSetup\.FormShow.*?\nend;", UNIT, re.S)
    assert show and "Place;" in show.group(0)
    assert "View.superview <> Content" in UNIT


def test_window_takes_the_keys() -> None:
    """With its Lazarus page hidden the form has no control to focus: the
    chart stayed key, and Escape went to the chart behind the window."""
    show = re.search(r"procedure TNativeSetup\.FormShow.*?\nend;", UNIT, re.S)
    assert show and "Application.QueueAsyncCall(@MakeKey, 0);" in show.group(0)
    assert "Application.RemoveAsyncCalls(Self);" in UNIT
    # Escape is caught by the window, since Lazarus has no control to send it to.
    assert "NSEvent.addLocalMonitorForEvents(matching: .keyDown)" in BRIDGE
    assert "event.keyCode == 53" in BRIDGE
    assert "NSApp.modalWindow === window" in BRIDGE
    # The monitor goes with the window.
    assert "NSEvent.removeMonitor(monitor)" in BRIDGE
    destroy = re.search(r"destructor TNativeSetup\.Destroy;.*?\nend;", UNIT, re.S)
    assert destroy and "TCelesteNativeSetup(FHost).detach;" in destroy.group(0)


def test_buttons_carry_their_titles() -> None:
    """A SwiftUI button draws its title itself; the NSButton under it has
    none, so neither tests nor tools could find 0h or Use system time."""
    for view in ("SetupToggle", "SetupButton"):
        body = re.search(rf"struct {view}: View \{{.*?\n\}}", BRIDGE, re.S)
        assert body and "SetupNSButton(" in body.group(0)
    assert "button.title = title" in BRIDGE
    assert "button.identifier = NSUserInterfaceItemIdentifier(identifier)" in BRIDGE


def test_time_zone_popup_keeps_to_the_window() -> None:
    """The time zone list has long entries; sized to the longest, the popup
    widened the form and pushed the labels out of the window."""
    assert 'SetupPopup(model: model, name: "TZComboBox", maxWidth: 300)' in LAYOUT


def test_every_option_shows_without_a_disclosure() -> None:
    """On a Mac the window shows all of its options; ΔT and the start of
    the Gregorian calendar were behind a More options disclosure."""
    assert "DisclosureGroup" not in LAYOUT
    assert 'model.label("Label135")' in LAYOUT
    # The Gregorian start sits after the column: its long label would push
    # every row right and the dividers out of the window.
    assert 'Text(model.label("Label12") + ":")' in LAYOUT
    # Those controls sit on the page's More options panel, which starts
    # hidden; open, the ΔT error note shows when the page shows it.
    assert "ConfigTime.f_config_time1.Panel8.Visible := True;" in MAIN


def test_check_box_titles_stay_on_one_line() -> None:
    """In a grid of equal columns Date format's Second wrapped before its
    last letter, and the boxes sat below the row's label."""
    checks = re.search(r"struct SetupChecks: View \{.*?\n\}", BRIDGE, re.S)
    assert checks
    assert "LazyVGrid" not in checks.group(0)
    assert ".fixedSize()" in checks.group(0)
    assert "HStack(alignment: .firstTextBaseline" in checks.group(0)
