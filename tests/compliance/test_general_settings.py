# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""macOS saves the configuration at quit and reads Settings > General from skychart.ini."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")


def _body(name: str) -> str:
    match = re.search(rf"\nprocedure Tf_main\.{name}\b.*?\nend;\n", MAIN, re.S)
    assert match, name
    return match.group(0)


def _cocoa_split(text: str, marker: str) -> tuple[str, str]:
    start = text.index("{$ifdef LCLCocoa}", text.index(marker) - 400)
    middle = text.index("{$else}", start)
    end = text.index("{$endif}", middle)
    return text[start:middle], text[middle:end]


def test_cocoa_always_saves_and_reads_the_new_keys() -> None:
    cocoa, other = _cocoa_split(_body("ReadPrivateConfig"), "LoadGeneralSettings(")
    assert "SaveConfigOnExit.Checked := True;" in cocoa
    assert "ReadBool(section, PromptSaveOnExitKey, DefaultPromptSaveOnExit)" in cocoa
    assert "ReadBool(section, NativeKeyboardShortcutsKey, DefaultNativeKeyboardShortcuts)" in cocoa
    assert "ConfirmSaveConfig := PromptSaveOnExit;" in cocoa
    assert "ApplyKeyboardShortcuts;" in cocoa
    # An upgrade must not bring the old prompt back from the old key.
    assert "'ConfirmSaveConfig'" not in cocoa and "'SaveConfigOnExit'" not in cocoa
    assert "ReadBool(section, 'ConfirmSaveConfig', ConfirmSaveConfig)" in other


def test_cocoa_writes_the_general_keys() -> None:
    cocoa, other = _cocoa_split(_body("SavePrivateConfig"), "PromptSaveOnExitKey")
    assert "WriteBool(section, PromptSaveOnExitKey, ConfirmSaveConfig);" in cocoa
    assert "WriteBool(section, NativeKeyboardShortcutsKey, NativeKeyboardShortcuts);" in cocoa
    assert "WriteBool(section, 'ConfirmSaveConfig', ConfirmSaveConfig);" in other


def test_first_launch_does_not_prompt_on_cocoa() -> None:
    assert (
        "{$ifdef LCLCocoa}\n    ConfirmSaveConfig := DefaultPromptSaveOnExit;\n    {$else}\n"
        "    ConfirmSaveConfig := True;\n    {$endif}"
    ) in MAIN


def test_the_quit_prompt_checkbox_updates_the_general_setting() -> None:
    assert (
        "ConfirmSaveConfig := not c1.Checked;\n            {$ifdef LCLCocoa}\n"
        '            // "Always save" here is the same choice as the General setting.\n'
        "            LoadGeneralSettings(ConfirmSaveConfig, NativeKeyboardShortcuts);"
    ) in MAIN


def test_cocoa_menu_drops_the_save_on_exit_toggle_and_listens_for_changes() -> None:
    match = re.search(r"\{\$ifdef LCLCocoa\}\n    ApplyMacAppearance;.*?\{\$endif\}", MAIN, re.S)
    assert match
    block = match.group(0)
    assert "MenuSaveConfigurationOnExit.Visible := False;" in block
    assert "OnGeneralSettingsChange := GeneralSettingsChange;" in block
    destroy = _body("FormDestroy")
    assert "OnGeneralSettingsChange := nil;" in destroy
    assert "FreeAndNil(OriginalShortCuts);" in destroy


def test_a_general_change_is_applied_and_saved_at_once() -> None:
    body = _body("GeneralSettingsChange")
    assert "ConfirmSaveConfig := PromptSaveOnExit;" in body
    assert "ApplyKeyboardShortcuts;" in body
    assert "inif.WriteBool('main', PromptSaveOnExitKey, ConfirmSaveConfig);" in body
    assert "inif.WriteBool('main', NativeKeyboardShortcutsKey, NativeKeyboardShortcuts);" in body


def test_shortcuts_are_recomputed_from_each_commands_original() -> None:
    body = _body("ApplyKeyboardShortcuts")
    assert "if OriginalShortCuts = nil then" in body
    assert (
        body.count("KeyboardShortCut(StrToInt(OriginalShortCuts[i]), NativeKeyboardShortcuts)") == 2
    )
    # Menu items bound to an action take the action's shortcut.
    assert "(TMenuItem(c).Action = nil)" in body


def test_chart_close_prompt_is_read_saved_and_on_by_default() -> None:
    """QA: closing a chart tab lost the chart without a word. Settings > General >
    Prompt for save on chart close, on by default, is kept in skychart.ini."""
    unit = (ROOT / "skychart/cu_general_settings.pas").read_text(encoding="utf-8")
    assert "PromptSaveOnChartCloseKey = 'PromptSaveOnChartClose';" in unit
    assert "DefaultPromptSaveOnChartClose = True;" in unit
    cocoa, _ = _cocoa_split(_body("ReadPrivateConfig"), "LoadGeneralSettings(")
    assert (
        "LoadPromptSaveOnChartClose(\n"
        "          ReadBool(section, PromptSaveOnChartCloseKey, DefaultPromptSaveOnChartClose));"
    ) in cocoa
    cocoa, _ = _cocoa_split(_body("SavePrivateConfig"), "PromptSaveOnExitKey")
    assert "WriteBool(section, PromptSaveOnChartCloseKey, PromptSaveOnChartClose);" in cocoa
    body = _body("GeneralSettingsChange")
    assert "inif.WriteBool('main', PromptSaveOnChartCloseKey, PromptSaveOnChartClose);" in body
    swift = (ROOT / "skychart/macos/Settings.swift").read_text(encoding="utf-8")
    assert 'title: "Prompt for save on chart close"' in swift
    assert "isOn: $model.promptsToSaveOnChartClose)" in swift
