# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""macOS has no File > Exit item; Quit in the app menu does the same job."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
FORM = (ROOT / "skychart/pu_main.lfm").read_text(encoding="latin-1")


def test_exit_and_its_separator_end_the_file_menu() -> None:
    # Hiding N1 is only safe while it is the separator just above Exit.
    assert re.search(
        r"object N1: TMenuItem\s+Caption = '-'\s+end\s+object MenuExit: TMenuItem\s+"
        r"Action = FileExit1\s+end\s+end\s+object SubEdit:",
        FORM,
    )


def test_cocoa_hides_exit_but_other_platforms_keep_it() -> None:
    match = re.search(r"\{\$ifdef LCLCocoa\}\n    ApplyMacAppearance;.*?\{\$endif\}", MAIN, re.S)
    assert match
    block = match.group(0)
    assert "MenuExit.Visible := False;" in block
    assert "N1.Visible := False;" in block
    assert MAIN.count("MenuExit.Visible") == 1
