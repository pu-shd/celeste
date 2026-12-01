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


def test_daemon_arms_chart_command_timer_after_initialization() -> None:
    main = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin1")
    daemon = main.split("else if cmd = '--daemon' then", 1)[1].split("    end", 1)[0]
    assert "InitTimer.Enabled" not in daemon
    initialization = main.split("procedure Tf_main.Init;", 1)[1].split(
        "procedure Tf_main.ShowReleaseNotes", 1
    )[0]
    ready = initialization.index("InitOK := True;")
    assert ready < initialization.index("InitTimer.Enabled := True;")
