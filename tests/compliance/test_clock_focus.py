# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""View > Clock showed LCL's "[TCustomForm.SetFocus] f_main:Tf_main Can not
focus" error on macOS. Once the charts move into window tabs the main form is
hidden, and SetFocus on a hidden form raises. On macOS the chart's window
takes the focus back while the tabs are on; other systems, and macOS before
the tabs are set up, still focus the main form."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")


def _clock() -> str:
    start = MAIN.index("procedure Tf_main.ViewClockExecute(Sender: TObject);")
    return MAIN[start : MAIN.index("\nend;", start)]


def test_showing_the_clock_focuses_the_chart_tab_on_macos() -> None:
    guarded = re.search(
        r"f_clock\.Show;\n\s*\{\$ifdef LCLCocoa\}\n(?:\s*//.*\n)*"
        r"\s*if ChartTabsOn then\n"
        r"\s*SelectChartWindow\(ChartTabForm\(MultiFrame1\.ActiveChild\)\)\n"
        r"\s*else\n\s*\{\$endif\}\n\s*f_main\.SetFocus;",
        _clock(),
    )
    assert guarded


def test_no_unguarded_main_form_focus_after_showing_the_clock() -> None:
    clock = _clock()
    assert clock.count("f_main.SetFocus;") == 1
