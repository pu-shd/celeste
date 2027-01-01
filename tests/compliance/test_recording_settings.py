# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, Settings > Advanced holds where DSS pictures are kept, from
Pictures, and how animations are recorded to a movie, from Date, Time, &
Calendar's Animation tab, which keeps its speed and Record switch. They
apply to every chart and are set once. The SwiftUI layouts of Pictures and
Date, Time, & Calendar leave them out; the Lazarus pages keep them, so
other systems and upstream merges are unchanged."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SWIFT = (ROOT / "skychart/macos/Settings.swift").read_text(encoding="utf-8")
PICTURES = (ROOT / "skychart/macos/SetupPictures.swift").read_text(encoding="utf-8")
DATETIME = (ROOT / "skychart/macos/SetupDateTime.swift").read_text(encoding="utf-8")
CORE = (ROOT / "skychart/cu_data_settings.pas").read_text(encoding="utf-8")
UI = (ROOT / "skychart/cu_data_settings_ui.pas").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/cu_sparkle_updates.pas").read_text(encoding="utf-8")
DECLS = (ROOT / "skychart/cu_swift_settings.pas").read_text(encoding="utf-8")
TIME_PAGE = (ROOT / "skychart/fu_config_time.pas").read_text(encoding="latin-1")
PICTURE_PAGE = (ROOT / "skychart/fu_config_pictures.pas").read_text(encoding="latin-1")
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
DRIVER = (ROOT / "tests/vm-e2e/settings-driver.m").read_text(encoding="utf-8")


def _code(swift: str) -> str:
    return re.sub(r"//.*", "", swift)


def test_advanced_pane_holds_the_archive_and_recording() -> None:
    pane = SWIFT[SWIFT.index("private struct AdvancedSettingsView") :]
    assert "PictureArchive(model: model)" in pane
    assert "MovieRecording(model: model)" in pane
    archive = SWIFT[SWIFT.index("private struct PictureArchive") :]
    for key in ("archive", "archiveFolder", "archivePrompt"):
        assert f'"{key}"' in archive, key
    recording = SWIFT[SWIFT.index("private struct MovieRecording") :]
    for key in (
        "animFolder",
        "animPrefix",
        "animFormat",
        "animFps",
        "animSize",
        "animWidth",
        "animHeight",
        "animOptions",
        "ffmpeg",
    ):
        assert f'"{key}"' in recording, key


def test_layouts_leave_out_what_settings_holds() -> None:
    for name in ("ArchiveBox", "ArchiveDirectory1", "ConfirmArchive"):
        assert f'"{name}"' not in _code(PICTURES), name
        assert f"{name}." in PICTURE_PAGE, name
    animation = _code(DATETIME[DATETIME.index("private struct AnimationPage") :])
    animation = animation[: animation.index("\n}\n")]
    for name in ("DirectoryEdit1", "Edit1", "Edit5", "fpsedit", "ComboBox1", "Edit2"):
        assert f'"{name}"' not in animation, name
        assert f"{name}." in TIME_PAGE, name
    # The speed and the Record switch stay with the animation.
    assert 'model.position("TrackBar1")' in animation
    assert 'SetupToggle(model: model, name: "CheckBox3")' in animation


def test_each_text_is_checked_and_saved_under_the_key_celeste_reads() -> None:
    for key, config in (
        ("animFolder", "AnimRecDir"),
        ("animPrefix", "AnimRecPrefix"),
        ("animFormat", "AnimRecExt"),
        ("animFps", "AnimFps"),
        ("animOptions", "AnimOpt"),
        ("ffmpeg", "Animffmpeg"),
        ("archiveFolder", "dssarchivedir"),
    ):
        assert f"ConfigKey := '{config}';" in CORE, key
        assert f"'{config}'" in MAIN, config
    assert "SaveSetting(Section, ConfigKey, Stored);" in UI
    assert "SaveSetting('dss', 'dss' + LowerCase(Key)" in UI
    assert "SaveSetting('main', 'AnimSize', IntToStr(Value));" in UI


def test_bridge_declares_the_text_messages_on_both_sides() -> None:
    for message in ("settingText:", "useSettingText:key:"):
        assert f"message '{message}'" in DECLS, message
        assert f"message '{message}'" in BRIDGE, message
        assert f"@objc({message})" in SWIFT, message
    assert "SettingHandlers.UseText := @UseTextSetting;" in UI


def test_e2e_opens_the_advanced_pane() -> None:
    assert '@"settings.advanced.recording"' in DRIVER
    assert "CheckDataSettings(^{ CheckAdvancedPane(next); })" in DRIVER


def test_advanced_is_one_column() -> None:
    """QA asked for every pane in one column: the two-column Network pane
    was unbalanced and twice as wide as the others, and Advanced was laid
    out the same way."""
    view = SWIFT[SWIFT.index("private struct AdvancedSettingsView") :]
    body = view[view.index("var body: some View {") : view.index("private var files")]
    assert "HStack(alignment: .top" not in body
    assert "Divider()" not in body
    assert ".frame(width: SettingsPane.width, alignment: .leading)" in body
    assert body.index("files") < body.index("PictureArchive") < body.index("MovieRecording")
