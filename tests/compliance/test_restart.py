# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Celeste must open again after a change that needs a restart, wherever it is
installed; the native restart test runs the actual launcher."""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_restart.pas").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")


def test_main_form_restarts_without_the_shell() -> None:
    """ExecNoWait(ParamStr(0)) ran the path through `sh` unquoted, so a path with
    a space (".../Celeste Test.app/...") was split and Celeste quit for good
    after turning off "Adjust the window size to the screen DPI"."""
    assert "ExecNoWait(ParamStr(0))" not in MAIN
    restart = MAIN[MAIN.index("if NeedRestart then") :][:120]
    assert "RestartProcess(ParamStr(0));" in restart


def test_restart_starts_the_executable_directly_on_unix() -> None:
    unix = UNIT[UNIT.index("{$ifdef unix}\n  Result") : UNIT.index("{$else}")]
    assert "ExecFork(Executable)" in unix
    assert "fpExit(127)" in unix


def test_native_suite_restarts_from_a_path_with_spaces() -> None:
    test = (ROOT / "tests/notices/restart.pas").read_text(encoding="utf-8")
    assert "'Celeste Test.app'" in test
    assert "RestartProcess(Child)" in test
    assert 'grep -Ex "PASS: [0-9]+ restart checks"' in SUITE
