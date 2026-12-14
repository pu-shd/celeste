# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Command-W is Close Chart's shortcut on macOS, and the main menu takes it
from whichever window is in front. With Settings in front, the key closed
the current chart. Close Chart now asks cu_close_key first, which closes the
front window instead when it is not a chart window."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_close_key.pas").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")
DRIVER = (ROOT / "tests/vm-e2e/settings-driver.m").read_text(encoding="utf-8")
HARNESS = (ROOT / "tests/vm-e2e/settings-e2e.zsh").read_text(encoding="utf-8")


def _routine(text: str, name: str) -> str:
    body = text[text.index("\nimplementation") :]
    match = re.search(rf"\n(?:procedure|function) {re.escape(name)}\b.*?\nend;\n", body, re.S)
    assert match, name
    return match.group(0)


def test_close_chart_lets_the_front_window_close_first_on_macos() -> None:
    close = _routine(MAIN, "Tf_main.BtnCloseChildClick")
    guard = close.index("CloseFrontWindowInstead(IsChartForm)")
    # The guard is macOS-only and runs before the chart closes.
    assert close.rindex("{$ifdef LCLCocoa}", 0, guard) < guard < close.index("{$endif}", guard)
    assert guard < close.index("MultiFrame1.ActiveChild.Close")
    assert "cu_close_key" in MAIN[: MAIN.index("\nimplementation")]


def test_chart_windows_are_the_main_window_and_chart_tabs() -> None:
    body = _routine(MAIN, "Tf_main.IsChartForm")
    assert "(Form = Self)" in body and "ChartFrameOf(Form) <> nil" in body


def test_only_closable_windows_are_closed_instead() -> None:
    assert "NSClosableWindowMask" in UNIT
    assert "performClose(nil)" in UNIT
    assert "NSApp.keyWindow" in UNIT


def test_native_suite_and_vm_check_cover_the_key() -> None:
    assert "tests/notices/close-key.pas" in SUITE
    assert 'grep -Ex "PASS: [0-9]+ close key checks"' in SUITE
    for check in (
        "close_key.shortcut",
        "close_key.settings_in_front",
        "close_key.settings_closed",
        "close_key.charts_kept",
        "close_key.chart_closed",
    ):
        assert f'@"{check}"' in DRIVER, check
    # The harness must let phase 2 finish these checks before it stops Celeste.
    assert 'wait_for 120 gone "$second"' in HARNESS
