# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, File > Print shows the system print panel (cu_chart_print,
cu_chart_page, ChartPrint.swift) instead of Celeste's own Print window. Its
paper and orientation controls replace Printer setup, which is hidden. The
Lazarus Print, Printer setup and Print preview windows stay for Linux and
upstream, and on macOS they are the fallback without the Swift object."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_chart_print.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/cu_chart_page.pas").read_text(encoding="utf-8")
SWIFT = (ROOT / "skychart/macos/ChartPrint.swift").read_text(encoding="utf-8")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")
DRIVER = (ROOT / "tests/vm-e2e/settings-driver.m").read_text(encoding="utf-8")


def _routine(text: str, name: str) -> str:
    body = text[text.index("\nimplementation") :]
    match = re.search(rf"\n(?:procedure|function) {re.escape(name)}\b.*?\nend;\n", body, re.S)
    assert match, name
    return match.group(0)


def _cocoa_only(text: str, needle: str) -> None:
    at = text.index(needle)
    block = text.rindex("{$ifdef LCLCocoa}", 0, at)
    assert "{$endif}" not in text[block:at], needle


def test_print_uses_the_system_panel_on_macos() -> None:
    for needle in (
        "cu_chart_print, cu_chart_page,",
        "ChartPrinter: TChartPrinter;",
        "ChartPrinter := CreateChartPrinter;",
        "if ShowNativePrint(Tf_chart(MultiFrame1.ActiveObject)) then",
        "FreeAndNil(ChartPrinter);",
        "FilePrintSetup1.Visible := False;",
    ):
        _cocoa_only(MAIN, needle)
    # The native panel comes before Celeste's own Print window.
    printing = _routine(MAIN, "Tf_main.Print1Execute")
    assert printing.index("ShowNativePrint(") < printing.index("f_print.showmodal")
    # The panel's preview replaces File > Print preview.
    assert (
        MAIN.count(
            "MenuPrintPreview.Visible := (cfgm.PrintMethod = 0)"
            "{$ifdef LCLCocoa} and (ChartPrinter = nil){$endif};"
        )
        == 3
    )
    assert "MenuPrintPreview.Visible := (cfgm.PrintMethod = 0);" not in MAIN


def test_printer_setup_is_hidden_on_macos() -> None:
    """The print panel already chooses the paper and orientation, so macOS
    shows no Page Setup or Printer setup: not in the File menu, not in the
    Print button's menu, and the action does nothing if something runs it.
    Linux keeps Printer setup."""
    _cocoa_only(MAIN, "FilePrintSetup1.Visible := False;")
    setup = _routine(MAIN, "Tf_main.FilePrintSetup1Execute")
    assert setup.index("if ChartPrinter <> nil then\n    exit;") < setup.index(
        "f_printsetup.showmodal"
    )
    assert "else if (act = 'Print1'){$ifdef LCLCocoa} and (ChartPrinter = nil){$endif} then" in MAIN
    # The system Page Setup sheet is gone with it.
    for text in (MAIN, UNIT, SWIFT):
        assert "Page Setup'" not in text
        assert "PageSetup" not in text
        assert "pageSetup" not in text
    assert "NSPageLayout" not in SWIFT


def test_the_lazarus_print_windows_stay() -> None:
    """Linux and upstream keep Print, Printer setup and Print preview; without the
    Swift object, macOS falls back to them."""
    lfm = (ROOT / "skychart/pu_main.lfm").read_text(encoding="latin-1")
    for item in (
        "object MenuPrint: TMenuItem",
        "object MenuPrintPreview: TMenuItem",
        "object MenuPrintSetup: TMenuItem",
    ):
        assert item in lfm
    for unit in ("pu_print.pas", "pu_printsetup.pas"):
        assert (ROOT / "skychart" / unit).exists()
    printing = _routine(MAIN, "Tf_main.Print1Execute")
    assert "PrintChart(" in printing
    native = _routine(MAIN, "Tf_main.ShowNativePrint")
    assert "Result := ChartPrinter <> nil;" in native
    assert "if JobClass = nil then\n    Exit;" in UNIT


def test_options_are_kept_only_when_printed() -> None:
    """The Celeste section starts from the saved print settings and saves them
    back only when the chart is printed (or saved as PDF), as the system keeps
    its own panel settings."""
    options = _routine(MAIN, "Tf_main.NativePrintOptions")
    for field in (
        "PrintColor",
        "PrintHeader",
        "PrintFooter",
        "PrintDesc",
        "PrtLeftMargin",
        "PrtRightMargin",
        "PrtTopMargin",
        "PrtBottomMargin",
        "PrintLandscape",
    ):
        assert f"cfgm.{field}" in options
    done = _routine(MAIN, "Tf_main.NativePrintDone")
    assert done.index("if not Printed then\n    exit;") < done.index("cfgm.PrintColor :=")
    assert "cfgm.PrintLandscape := Options.Landscape;" in done


def test_page_is_drawn_as_printchart_draws_it() -> None:
    """The page follows Tf_chart.PrintChart: the printing copy of the chart, the
    printable colors, margins with header and footer, and fonts in points at
    the page's resolution."""
    for needle in (
        "Chart.prtsc := Tskychart.Create(Chart);",
        "sc.cfgsc.Assign(Chart.sc.cfgsc);",
        "sc.cfgsc.UseSystemTime := False;",
        "Chart.plot.cfgplot.color := DfWBColor;",
        "mm2pi(Options.TopMargin + HeaderHeight, Resolution)",
        "sc.plot.cfgchart.onprinter := True;",
        "sc.plot.cbmp.Draw(Canvas, 0, 0, True);",
    ):
        assert needle in PAGE, needle
    assert "Canvas.Font.PixelsPerInch := Resolution;" in UNIT
    # An exception must not unwind through the print panel's Objective-C frames.
    draw = UNIT[UNIT.index("procedure TChartPrintTarget.drawChartWidth") :]
    draw = draw[: draw.index("\nend;\n")]
    assert "except" in draw


def test_swift_print_panel() -> None:
    """The system panel shows copies, paper, orientation and preview, plus a
    Celeste section whose changes redraw the preview."""
    assert "NSPrintPanelAccessorizing" in SWIFT
    assert ".showsCopies, .showsPaperSize, .showsOrientation, .showsPreview" in SWIFT
    assert 'title = "Celeste"' in SWIFT
    assert '["Color", "Black and white", "As on screen"]' in SWIFT
    for path in (
        "job.colorMode",
        "job.printsHeader",
        "job.printsFooter",
        "job.headerText",
        "job.leftMargin",
        "job.rightMargin",
        "job.topMargin",
        "job.bottomMargin",
    ):
        assert f'"{path}"' in SWIFT
    for name in (
        "colorMode",
        "printsHeader",
        "printsFooter",
        "headerText",
        "leftMargin",
        "rightMargin",
        "topMargin",
        "bottomMargin",
    ):
        assert f"@objc public dynamic var {name}" in SWIFT, name
    # A sheet on the chart window; Pascal drawing is not thread safe.
    assert "operation.runModal(" in SWIFT
    assert "operation.canSpawnSeparateThread = false" in SWIFT
    # No private AppKit keys.
    assert 'forKey: "_' not in SWIFT
    for selector in (
        "drawChartWidth:height:resolution:colorMode:header:footer:title:left:right:top:bottom:",
        "printFinished:",
        "makeWithSource:",
        "runIn:jobTitle:",
        "writePDFTo:jobTitle:",
    ):
        assert selector in UNIT, selector


def test_built_linted_and_tested() -> None:
    assert "skychart/macos/ChartPrint.swift" in BUILD
    assert "macos/ChartPrint.swift" in MAKEFILE
    assert "skychart/macos/ChartPrint.swift" in SUITE
    assert "tests/notices/chart-print.pas" in SUITE
    assert 'grep -Ex "PASS: [0-9]+ chart print checks"' in SUITE
    assert "PASS: without the Swift object Celeste keeps its Print window" in SUITE
    assert "CheckPrintPanel" in DRIVER
