# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Upstream opens the Info window modally with the release notes on the first
launch and on any launch after the profile's version falls behind the app's.
Each upstream merge raises that version, so every Celeste update greeted the
user with upstream's notes. On macOS the changelog and the Sparkle update
window carry the release notes, so ShowReleaseNotes opens nothing there; it
still closes the splash, as the first launch goes on to the Observatory setup.
The profile is still migrated (UpdateConfig), and other systems keep
upstream's window."""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def main_source() -> str:
    return (ROOT / "skychart" / "pu_main.pas").read_text(encoding="latin-1")


def body(text: str, header: str) -> str:
    start = text.index(header)
    return text[start : text.index("\nend;", start)]


def test_release_notes_never_open_on_macos() -> None:
    notes = body(main_source(), "procedure Tf_main.ShowReleaseNotes(")
    guard = "{$ifdef LCLCocoa}"
    assert guard in notes, "ShowReleaseNotes has no macOS guard"
    cocoa = notes[notes.index(guard) : notes.index("{$endif}", notes.index(guard))]
    assert "exit;" in cocoa
    # The splash closes first; the notes window is never reached.
    assert notes.index("f_splash.Close;") < notes.index(guard)
    assert notes.index(guard) < notes.index("f_info.showmodal;")


def test_both_launch_paths_go_through_the_guard() -> None:
    text = main_source()
    assert text.count("ShowReleaseNotes(") == 4  # declaration, definition, two calls
    assert "ShowReleaseNotes(True);" in body(text, "procedure Tf_main.FirstSetup;")
    upgrade = (
        "and (config_version < cdcver) and Application.ShowMainForm then\n"
        "      ShowReleaseNotes(False);"
    )
    assert upgrade in text


def test_the_profile_is_still_migrated() -> None:
    assert "if config_version < cdcver then\n    UpdateConfig;" in main_source()
