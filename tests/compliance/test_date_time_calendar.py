# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, with the SwiftUI Setup windows, Setup > Calendar's one setting,
the height of the calendar's graphs, is set in Date & Time, renamed Date,
Time, & Calendar, and Calendar is hidden. Linux, and macOS without the Swift
object, keep Setup > Calendar, so every change is under LCLCocoa and asks
whether the SwiftUI windows are linked."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
CALENDAR = (ROOT / "skychart/cu_setup_calendar.pas").read_text(encoding="utf-8")
CALENDAR_PAGE = (ROOT / "skychart/fu_config_calendar.lfm").read_text(encoding="latin-1")
CALENDAR_CODE = (ROOT / "skychart/fu_config_calendar.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupDateTime.swift").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")


def cocoa_blocks() -> str:
    """Every LCLCocoa block of pu_main, joined."""
    return "\n".join(re.findall(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", MAIN, re.S))


def procedure(name: str) -> str:
    start = MAIN.index(f"procedure Tf_main.{name}(")
    return MAIN[start : MAIN.index("\nend;", start)]


def test_window_is_named_for_the_calendar_when_linked() -> None:
    assert "rsDateTimeAndCalendar = 'Date, Time, & Calendar';" in UNIT
    assert "function NativeSetupLinked: Boolean;" in UNIT
    assert "NSClassFromString(NSSTR('CDCNativeSetup')) <> nil" in UNIT
    set_lang = re.search(
        r"SetupTime\.hint := rsSetDateAndTi;\n  \{\$ifdef LCLCocoa\}\n(.*?)\{\$endif\}", MAIN, re.S
    )
    assert set_lang
    caption = set_lang.group(1)
    assert "if NativeSetupLinked then" in caption
    assert "StringReplace(rsDateTimeAndCalendar, '&', '&&', [rfReplaceAll])" in caption
    # Without the Swift object the window keeps its name.
    assert "StringReplace(rsDateAndTime, '&', '&&', [rfReplaceAll])" in caption


def test_calendar_is_hidden_and_opens_date_time_when_linked() -> None:
    assert "MenuCalendarConfig.Visible := not NativeSetupLinked;" in cocoa_blocks()
    execute = procedure("SetupCalendarExecute")
    redirect = re.search(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", execute, re.S)
    assert redirect and "if NativeSetupLinked then" in redirect.group(1)
    assert "SetupTimePage(-1);" in redirect.group(1)
    # Everywhere else, Setup > Calendar opens as before.
    assert execute.rstrip().endswith("SetupCalendarPage(-1);")
    # The window itself is unchanged, for Linux and the Lazarus fallback.
    assert "ConfigCalendar := Tf_configcalendar.Create(self);" in procedure("SetupCalendarPage")


def test_the_field_is_added_only_with_the_layout() -> None:
    time = procedure("SetupTimePage")
    cocoa = re.findall(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", time, re.S)
    assert any(
        "rsDateTimeAndCalendar) <> nil then" in block
        and "TCalendarSetting.Attach(ConfigTime.f_config_time1, ConfigTime.f_config_time1.csc);"
        in block
        for block in cocoa
    )
    # Shown once the chart's settings are assigned, before the window shows.
    load = time.index("LoadCalendarSetting(ConfigTime.f_config_time1);")
    assert time.index("ConfigTime.f_config_time1.csc.Assign(sc.cfgsc);") < load
    assert load < time.index("ConfigTime.showmodal;")
    # Named once, in the LCLCocoa uses clause.
    assert MAIN.count("cu_setup_calendar") == 1
    assert "cu_native_setup, cu_setup_calendar, cu_telescope_autoconnect" in MAIN


def test_the_field_matches_setup_calendar() -> None:
    """Same setting, same range, same captions as Setup > Calendar."""
    assert "csc.CalGraphHeight := LongEdit1.Value;" in CALENDAR_CODE
    assert re.search(r"MinValue = 100\s+MaxValue = 500", CALENDAR_PAGE)
    assert "FHeight.MinValue := 100;" in CALENDAR
    assert "FHeight.MaxValue := 500;" in CALENDAR
    assert "FConfig.CalGraphHeight := FHeight.Value;" in CALENDAR
    for caption in ("rsCalendar", "rsCalendarGrap", "rsGraphHeight"):
        assert caption in CALENDAR
        assert caption in CALENDAR_CODE
    assert 'SetupNote(text: "100\u2013500")' in LAYOUT


def test_calendar_tab_ends_the_window() -> None:
    tabs = re.findall(r'\.tabItem \{ Text\(model\.label\("(\w+)"\)\) \}', LAYOUT)
    assert tabs == ["Page1", "Page2", "Page3", "CalendarTab"]
    assert 'SetupField(model: model, name: "CalGraphHeight"' in LAYOUT


def test_notice_test_runs() -> None:
    assert "tests/notices/calendar-setting.pas" in SUITE
    run = '"$binary_root/calendar-setting" | grep -Ex "PASS: [0-9]+ calendar setting checks"'
    assert run in SUITE
