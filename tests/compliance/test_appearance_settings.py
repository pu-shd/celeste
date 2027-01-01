# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, Settings > Appearance holds the choices of Chart > Display that
apply to every chart: night vision's colour, the chart's position in the
title bar and text-only object details, with a menu bar icon whose panel
shows the chart's details. Chart > Display's SwiftUI layout leaves them out;
its Lazarus page keeps them, so other systems and upstream merges are
unchanged.

QA asked for two changes: the chart information written in the menu bar
crowded it, so a menu bar icon with a panel replaces it; and macOS has one
icon set, so the icon theme is not offered."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
STATUS_SWIFT = (ROOT / "skychart/macos/ChartStatus.swift").read_text(encoding="utf-8")
STATUS = (ROOT / "skychart/cu_chart_status.pas").read_text(encoding="utf-8")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
DISPLAY_PAGE = (ROOT / "skychart/fu_config_display.pas").read_text(encoding="latin-1")
SWIFT = (ROOT / "skychart/macos/Settings.swift").read_text(encoding="utf-8")
DISPLAY = (ROOT / "skychart/macos/SetupDisplay.swift").read_text(encoding="utf-8")
CORE = (ROOT / "skychart/cu_data_settings.pas").read_text(encoding="utf-8")
UI = (ROOT / "skychart/cu_data_settings_ui.pas").read_text(encoding="utf-8")
HOOKS = (ROOT / "skychart/cu_app_settings.pas").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/cu_sparkle_updates.pas").read_text(encoding="utf-8")
DECLS = (ROOT / "skychart/cu_swift_settings.pas").read_text(encoding="utf-8")
DRIVER = (ROOT / "tests/vm-e2e/settings-driver.m").read_text(encoding="utf-8")

MESSAGES = (
    "settingFlag:",
    "setSettingFlag:key:",
    "settingChoices:",
    "settingChoice:",
    "setSettingChoice:key:",
)


def _routine(source: str, name: str) -> str:
    start = source.index(f"procedure {name}")
    return source[start : source.index("\nend;", start)]


def test_appearance_pane_has_a_charts_section() -> None:
    pane = SWIFT[SWIFT.index("private struct AppearanceSettingsView") :]
    assert "ChartAppearance(model: model)" in pane
    charts = SWIFT[SWIFT.index("private struct ChartAppearance") :]
    charts = re.sub(r"//.*", "", charts[: charts.index("\n}\n")])
    assert 'model.settingChoice("nightColor")' in charts
    for key in ("menuBarIcon", "titlePosition", "textOnlyDetail"):
        assert f'model.settingFlag("{key}")' in charts
    assert '"Show menu bar icon"' in charts


def test_theme_and_chart_information_are_not_offered() -> None:
    """One icon set on macOS, and chart information as menu bar text
    crowded the menus: neither is a control of the pane."""
    charts = SWIFT[SWIFT.index("private struct ChartAppearance") :]
    charts = re.sub(r"//.*", "", charts[: charts.index("\n}\n")])
    assert '"theme"' not in charts
    assert "Icon Theme" not in charts
    assert '"chartInfo"' not in charts
    assert "'chartInfo'" not in CORE
    assert "'ShowChartInfo'" not in CORE


def test_menu_bar_icon_shows_the_chart_details_in_a_panel() -> None:
    assert "@objc(CDCChartStatus)" in STATUS_SWIFT
    assert "NSStatusBar.system.statusItem" in STATUS_SWIFT
    assert "NSPopover()" in STATUS_SWIFT
    assert "objcclass external name 'CDCChartStatus'" in STATUS
    assert "NSClassFromString(NativeStr('CDCChartStatus'))" in STATUS
    # The details, one per line, from the chart in front, instead of the
    # menu bar text.
    top = _routine(MAIN, "Tf_main.SetTopMessage")
    cocoa = re.findall(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", top, re.S)
    assert cocoa and "Tf_chart(Sender).sc.GetChartInfo(LineEnding)" in cocoa[0]
    assert "ShowChartStatus(" in cocoa[0]
    assert cocoa[0].index("ShowChartStatus(") < top.index("if cfgm.ShowChartInfo then")
    # Saved under [main] MenuBarIcon, read at the first chart message.
    assert "MenuBarIconConfigKey = 'MenuBarIcon';" in CORE
    assert "ReadBool('main', MenuBarIconConfigKey, False)" in CORE
    assert "Changed(MenuBarIconConfigKey, BoolToStr(Value, '1', '0'), Key);" in UI
    assert "SetChartStatusShown(MenuBarIconIn(Ini));" in UI
    for text in (BUILD, SUITE, MAKEFILE):
        assert "ChartStatus.swift" in text


def test_display_layout_leaves_out_what_settings_holds() -> None:
    for name in ('"ThemeList"', '"GroupNightColor"', '"ShowChartInfo"', '"ShowTitle"'):
        assert f"name: {name}" not in DISPLAY, name
        assert name not in re.sub(r"//.*", "", DISPLAY), name
    assert 'name: "CheckBox6"' not in DISPLAY
    # Hidden, not removed: the Lazarus page still has them everywhere.
    for control in ("ThemeList", "GroupNightColor", "ShowChartInfo", "ShowTitle", "CheckBox6"):
        assert f"{control}." in DISPLAY_PAGE, control


def test_bridge_declares_each_message_on_both_sides() -> None:
    for message in MESSAGES:
        assert f"message '{message}'" in DECLS, message
        assert f"message '{message}'" in BRIDGE, message
        assert f"@objc({message})" in SWIFT, message
    for handler in ("Flag", "SetFlag", "Choices", "Choice", "SetChoice"):
        assert f"SettingHandlers.{handler} := @" in UI, handler
    assert "SettingHandlers: TSettingHandlers;" in HOOKS


def test_each_choice_is_saved_under_the_key_celeste_reads() -> None:
    assert "Changed('Theme', Name, Key);" in UI
    assert "Changed('NightColor', IntToStr(Value), Key);" in UI
    assert "Changed(DisplayConfigKey(Key), BoolToStr(Value, '1', '0'), Key);" in UI
    assert "WriteString(section, 'Theme', cfgm.ThemeName);" in MAIN
    assert "WriteInteger(section, 'NightColor', cfgm.NightColor);" in MAIN
    for key in ("ShowTitlePos", "TextOnlyDetail"):
        assert f"Result := '{key}'" in CORE, key
        assert f"'{key}', cfgm.{key}" in MAIN, key


def test_changes_apply_as_chart_display_applies_them() -> None:
    blocks = "\n".join(re.findall(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", MAIN, re.S))
    assert "DataSettings.DisplayChanged := DisplaySettingChanged;" in blocks
    apply = _routine(MAIN, "Tf_main.DisplaySettingChanged")
    assert "SetTheme" in apply
    assert apply.count("ViewNightVision.Execute;") == 2
    assert "RefreshAllChild(False);" in apply


def test_e2e_drives_the_section_and_finds_it_kept() -> None:
    assert '@"settings.appearance.charts"' in DRIVER
    assert '@"settings.appearance.kept"' in DRIVER
    assert '@"settings.appearance.menu_bar_icon"' in DRIVER
    # The restart switch is found by its place, after the three charts' ones.
    assert "NSButton *toggle = AppearanceSwitch(settings, 3);" in DRIVER
