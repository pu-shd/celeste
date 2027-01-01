# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""macOS Settings > Advanced replaces the database, personal data and screen
resolution boxes of Setup > General; the native test drives the panes."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
SETUP = (ROOT / "skychart/fu_config_system.pas").read_text(encoding="latin-1")
SWIFT = (ROOT / "skychart/macos/Settings.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/cu_sparkle_updates.pas").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_advanced_settings.pas").read_text(encoding="utf-8")


def _routine(text: str, name: str) -> str:
    body = text[text.index("\nimplementation") :]
    match = re.search(rf"\n(?:procedure|function) {re.escape(name)}\b.*?\nend;\n", body, re.S)
    assert match, name
    return match.group(0)


def test_setup_general_hides_the_moved_boxes_on_macos() -> None:
    """Setup > General showed the database, Check, Personal data and Screen
    resolution boxes; on macOS Settings holds them, so Setup hides them."""
    init = _routine(SETUP, "Tf_config_system.Init")
    darwin = init[
        init.index("{$ifdef darwin}") : init.index("{$endif}", init.index("{$ifdef darwin}"))
    ]
    for box in ("SqliteBox", "GroupBox1", "GroupBoxDir", "GroupBox2"):
        assert f"{box}.Visible := False;" in darwin


def test_settings_has_an_advanced_pane_with_native_pickers() -> None:
    # Advanced stays last, as in Safari.
    assert "case general, appearance, data, network, sharing, updates, advanced" in SWIFT
    assert 'case .advanced: return "Advanced"' in SWIFT
    start = SWIFT.index("private struct AdvancedSettingsView")
    # The pane's own struct: its archive and recording sections have their
    # own Choose… buttons.
    view = SWIFT[start : SWIFT.index("\n}\n", start)]
    assert "NSOpenPanel" in SWIFT and "SettingsSheet.open(" in view
    assert 'Button("Check Database", action: checkDatabase)' in view
    assert view.count('Button("Choose…"') == 2
    assert "folders: true" in view and "folders: false" in view


def test_screen_resolution_is_on_the_appearance_pane() -> None:
    appearance = SWIFT[
        SWIFT.index("private struct AppearanceSettingsView") : SWIFT.index(
            "private struct PathSection"
        )
    ]
    assert "settings.appearance.screenScaling" in appearance
    # The choice restarts Celeste, so the toggle asks first, as Setup did.
    assert 'confirm: "Restart"' in appearance


def test_the_main_form_supplies_the_advanced_settings() -> None:
    for handler in (
        "DatabaseFile",
        "UseDatabaseFile",
        "CheckDatabase",
        "PersonalDataFolder",
        "UsePersonalDataFolder",
        "ScreenScaling",
        "SetScreenScaling",
    ):
        assert f"AdvancedSettings.{handler} := Advanced{handler};" in MAIN
    assert "ClearAdvancedSettings;" in MAIN
    use_db = _routine(MAIN, "Tf_main.AdvancedUseDatabaseFile")
    # As applying Setup with a new database, and kept without a save at quit.
    assert use_db.index("ConnectDB;") < use_db.index("RefreshAllChild(False);")
    assert "inif.WriteString('main', 'db', cfgm.db);" in use_db
    assert "cdcdb.checkDBConfig(cfgm)" in _routine(MAIN, "Tf_main.AdvancedCheckDatabase")
    for name in ("AdvancedUsePersonalDataFolder", "AdvancedSetScreenScaling"):
        assert "SaveConfigAndRestart;" in _routine(MAIN, f"Tf_main.{name}")


def test_refused_files_and_folders_never_reach_the_main_form() -> None:
    use_db = _routine(UNIT, "UseDatabaseFile")
    assert use_db.index("IsSQLiteDatabase(Path)") < use_db.index(
        "AdvancedSettings.UseDatabaseFile(Path)"
    )
    use_folder = _routine(UNIT, "UsePersonalDataFolder")
    assert use_folder.index("PersonalDataFolderProblem(Folder)") < use_folder.index(
        "AdvancedSettings.UsePersonalDataFolder(Folder)"
    )
    for selector in (
        "useDatabaseFile:",
        "checkDatabase",
        "usePersonalDataFolder:",
        "setScreenScaling:",
    ):
        assert f"message '{selector}'" in BRIDGE
