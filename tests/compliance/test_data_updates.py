# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Update's data items show one progress window and a message on macOS.

Upstream's Update > Asteroid, Comet, Great Red Spot and Satellite items open
Solar System or the Calendar, press their download buttons and close them,
and DeltaT shows a download dialog per file. QA found the windows came and
went without saying what happened, and the Great Red Spot said nothing at
the end. On macOS each item now runs in cu_update_progress's window
(UpdateProgress.swift) on the threaded downloader, then a native alert says
what was updated, or the diagnostic alert says what failed. Other systems
keep upstream's path.
"""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKYCHART = ROOT / "skychart"

HANDLERS = {
    "MenuUpdDeltaTClick": "UpdateDeltaTNative",
    "MenuUpdGrsClick": "UpdateGrsNative",
    "MenuUpdCometClick": "UpdateCometsNative",
    "MenuUpdAsteroidClick": "UpdateAsteroidsNative",
    "MenuUpdSatelliteClick": "UpdateSatellitesNative",
}


def source(name: str) -> str:
    return (SKYCHART / name).read_text(encoding="utf-8", errors="replace")


def body(text: str, header: str) -> str:
    start = text.index(header)
    return text[start : text.index("\nend;\n", start)]


def test_each_item_takes_the_native_path_first_on_macos() -> None:
    main = source("pu_main.pas")
    for handler, native in HANDLERS.items():
        code = body(main, f"procedure Tf_main.{handler}(Sender: TObject);")
        cocoa = code[code.index("{$ifdef LCLCocoa}") : code.index("{$endif}")]
        assert f"{native};" in cocoa and "exit;" in cocoa, handler
        # The upstream path stays after it, for other systems.
        assert code.index("{$endif}") < len(code) - 20, handler


def test_native_updates_borrow_no_window() -> None:
    main = source("pu_main.pas")
    for native in HANDLERS.values():
        code = body(main, f"procedure Tf_main.{native};")
        assert "if DataUpdateRunning then" in code, native
        assert "TUpdateProgress.Create(" in code, native
        assert "Progress.Done(" in code, native
        for shown in ("ConfigSolsys.Show", "f_calendar.Show", "QuickDownload(", "ShowMessage("):
            assert shown not in code, (native, shown)
    prepare = body(main, "procedure Tf_main.PrepareSolsysForUpdate;")
    assert "Page.Init;" in prepare and "ConfigSolsys.Show" not in prepare
    # Comets: the old ones stay until the new elements are downloaded.
    comets = body(main, "procedure Tf_main.UpdateCometsNative;")
    assert comets.index("DownloadList(cfgm.CometUrlList") < comets.index("DelComAllClick")


def test_progress_window_downloads_on_the_thread() -> None:
    unit = source("cu_update_progress.pas")
    assert "THTTPBigDownload.Create(True)" in unit
    assert "CheckSynchronize(20);" in unit
    assert "Wait.Thread.Abort;" in unit
    # A failed download leaves the old file: it lands beside it first.
    assert "Part := FileName + '.part';" in unit and "RenameFile(Part, FileName)" in unit
    assert "ShowNativeSetup(FForm, FHolder, 'updateprogress', Title, FForm);" in unit
    assert "ShowAlert(akInformation, Message, Info, ['OK']);" in unit
    assert "ShowDiagnosticError(Format(rsCouldntUpdate" in unit
    # A server turning requests away (503) is not a connection problem.
    fail = body(unit, "procedure TUpdateProgress.Fail(")
    assert fail.index("Pos('Unavailable', FLastError) > 0") < fail.index("rsServerLimited")
    fail = body(unit, "procedure TUpdateProgress.Fail(")
    assert fail.index("if FStopped then") < fail.index("ShowDiagnosticError(")


def test_layout_is_registered_and_built() -> None:
    swift = source("macos/UpdateProgress.swift")
    assert 'model.text("Step")' in swift and 'model.text("Detail")' in swift
    assert 'identifier: "update.stop"' in swift and 'model.press("Stop")' in swift
    assert 'case "updateprogress":' in source("macos/NativeSetup.swift")
    assert "macos/UpdateProgress.swift" in source("Makefile.in")
    for script in ("swift-settings.sh", "about-credit.sh"):
        assert "UpdateProgress.swift" in (ROOT / "scripts" / script).read_text(), script


def test_alerts_are_native_on_macos() -> None:
    ui = source("cu_diagnostics_ui.pas")
    # The implementation, after the interface's declaration.
    start = ui.rindex("function ShowAlert(")
    alert = ui[start : ui.index("\nend;\n", ui.index("{$endif}", start))]
    cocoa = alert[alert.index("{$ifdef LCLCocoa}") : alert.index("{$else}")]
    assert "NSAlert.alloc.init" in cocoa and "runModal" in cocoa
    assert "QuestionDlg(" in alert[alert.index("{$else}") :]
    show = ui[ui.rindex("procedure ShowDiagnosticError(") :]
    show = show[: show.index("\nend;\n")]
    assert "ShowAlert(akError, Summary, Body, ['OK', 'Copy Report'])" in show
    assert "QuestionDlg" not in show


def test_native_suite_runs_the_vectors() -> None:
    script = (ROOT / "scripts" / "about-credit.sh").read_text()
    assert "tests/notices/data-updates.pas" in script
    assert 'grep -Ex "PASS: [0-9]+ data update checks"' in script


def test_one_request_per_file_on_macos() -> None:
    """ap-i.net's host answers 503 to bursts of requests.

    Upstream asks for each file's size with a HEAD request before the GET,
    two requests a file. On macOS the GET's Content-Length gives the size.
    """
    unit = source("cu_httpdownload.pas")
    execute = body(unit, "procedure THTTPBigDownload.Execute;")
    cocoa = execute[execute.index("{$ifdef LCLCocoa}") : execute.index("{$else}")]
    assert "FFileSize := 0;" in cocoa and "HTTP_FileSize" not in cocoa
    other = execute[execute.index("{$else}") : execute.index("{$endif}", execute.index("{$else}"))]
    assert "FFileSize := HTTP_FileSize(http, Furl);" in other
    monitor = body(unit, "procedure THTTPBigDownload.SockMonitor(")
    assert "FFileSize := http.DownloadSize;" in monitor


def test_busy_server_retries_wait_long() -> None:
    """Quick retries only add to a burst the server is turning away."""
    unit = source("cu_update_progress.pas")
    download = body(unit, "function TUpdateProgress.Download(")
    assert "Waits: array[1..2] of Integer = (15, 45);" in download
    assert "Detail(Format(rsServerBusy, [Left]));" in download
    assert "if FStopped then" in download
