# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Catalog install failures and unexpected errors get a clear alert and a
diagnostic report on macOS.

The download thread calls the catalog window's DownloadComplete through
Synchronize, which re-raises any error in the thread. The thread then
reported it as "Download error: Access violation" although the download had
worked, and nothing was logged unless verbose tracing was on. A user could
only send a screenshot of that one line. On macOS the installer now catches
each step (download, unpack, add to charts), names it, logs it, and offers
Copy Report; any other unhandled error goes through the same alert; and
Help > Copy Diagnostic Report copies the log on request. Other systems keep
upstream's messages, so each change sits under {$ifdef LCLCocoa}.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKYCHART = ROOT / "skychart"


def source(name: str) -> str:
    return (SKYCHART / name).read_text(encoding="utf-8", errors="replace")


def body(text: str, header: str) -> str:
    start = text.index(header)
    return text[start : text.index("\nend;\n\nprocedure", start)]


def cocoa_blocks(text: str) -> list[str]:
    return re.findall(r"\{\$ifdef LCLCocoa\}(.*?)\{\$(?:else|endif)\}", text, re.S)


def test_activation_errors_cannot_escape_to_the_download_thread() -> None:
    complete = body(source("pu_updcatalog.pas"), "procedure Tf_updcatalog.DownloadComplete;")
    guarded = [b for b in cocoa_blocks(complete) if "ActivateCatalog;" in b]
    assert guarded, "ActivateCatalog is not guarded on macOS"
    block = guarded[0]
    assert block.index("try") < block.index("ActivateCatalog;") < block.index("except")
    assert "cisActivate" in block and "ExceptionDetail(E)" in block


def test_each_install_step_is_named_on_macos() -> None:
    text = source("pu_updcatalog.pas")
    for header, steps in {
        "procedure Tf_updcatalog.DownloadComplete;": {"cisUnpack", "cisActivate", "cisDownload"},
        "procedure Tf_updcatalog.DownloadError;": {"cisDownload"},
        "procedure Tf_updcatalog.DownloadListComplete;": {
            "cisUnpack",
            "cisActivate",
            "cisDownload",
        },
    }.items():
        blocks = "".join(cocoa_blocks(body(text, header)))
        for step in steps:
            assert step in blocks, f"{header} does not report {step}"


def test_other_systems_keep_upstream_messages() -> None:
    text = source("pu_updcatalog.pas")
    for message in (
        "ShowMessage('Unzip error : '+E.Message)",
        "ShowMessage('Download error: '+httpdownload.HttpErr);",
    ):
        for match in re.finditer(re.escape(message), text):
            before = text[: match.start()]
            assert before.rfind("{$else}") > before.rfind("{$ifdef LCLCocoa}") >= 0, message


def test_user_abort_is_not_reported_as_a_failure() -> None:
    error = body(source("pu_updcatalog.pas"), "procedure Tf_updcatalog.DownloadError;")
    cocoa = cocoa_blocks(error)[0]
    assert cocoa.index("if FAbort then") < cocoa.index("ShowCatalogInstallError")


def test_unexpected_errors_use_the_diagnostic_handler() -> None:
    main = source("pu_main.pas")
    create = body(main, "procedure Tf_main.FormCreate(Sender: TObject);")
    setup = [b for b in cocoa_blocks(create) if "DiagnosticsInit(" in b]
    assert setup and "InstallDiagnosticExceptionHandler;" in setup[0]
    # The log starts once the profile folder is known.
    assert create.index("GetAppDir;") < create.index("DiagnosticsInit(")
    assert any(
        "ShowDiagnosticError(" in b for b in cocoa_blocks(body(main, "procedure Tf_main.Init;"))
    )
    ui = source("cu_diagnostics_ui.pas")
    assert "Application.OnException := @Handler.HandleException;" in ui
    assert "'Copy Report'" in ui


def test_repeated_errors_do_not_stack_alerts() -> None:
    ui = source("cu_diagnostics_ui.pas")
    handler = ui[ui.index("procedure TDiagnosticExceptionHandler.HandleException") :]
    assert handler.index("RepeatSeconds") < handler.index("ShowDiagnosticError(")
    show = ui[ui.index("procedure ShowDiagnosticError") :]
    assert show.index("if Showing then Exit;") < show.index("ShowAlert(akError")


def test_help_menu_copies_the_report() -> None:
    main = source("pu_main.pas")
    assert "MacItem.Caption := 'Copy Diagnostic Report';" in main
    assert "SubHelp.Insert(MenuBugReport.MenuIndex + 1, MacItem);" in main
    handler = body(main, "procedure Tf_main.MenuCopyDiagnosticsClick(Sender: TObject);")
    assert "CopyDiagnosticReport;" in handler


def test_report_never_reads_settings() -> None:
    core = source("cu_diagnostics.pas")
    # The report is built from versions and the log only, so the observatory
    # location and other settings cannot leak into a support email.
    assert "IniFiles" not in core and "skychart.ini" not in core
    assert "RedactPaths(Result" in core


def test_vectors_run_in_the_native_build() -> None:
    script = (ROOT / "scripts" / "about-credit.sh").read_text(encoding="utf-8")
    assert "tests/notices/diagnostics.pas" in script
    assert 'grep -Ex "PASS: [0-9]+ diagnostics checks"' in script
