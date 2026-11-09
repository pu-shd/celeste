# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_startup_registers_exit_audit_before_forms_and_logs_exceptions() -> None:
    main = (ROOT / "skychart/cdc.lpr").read_text()
    assert "InstallStartupTrace(@StartupTraceLog)" in main
    install = main.index("InstallStartupTrace(@StartupTraceLog)")
    assert install < main.index("Application.Initialize")
    assert "MarkStartupComplete" in main
    assert "WriteTrace('Startup exception at ' + step + ': ' + E.ClassName)" in main
    trace = (ROOT / "skychart/u_startup_trace.pas").read_text()
    assert "AddExitProc(@TraceProcessExit)" in trace
    assert "Startup stopped before completion" in trace
    assert "ExitCode" in trace
    assert "all: startup-trace-check" in (ROOT / "skychart/Makefile.in").read_text()
    assert "startup-trace-vectors.sh" in (ROOT / "skychart/Makefile.in").read_text()
