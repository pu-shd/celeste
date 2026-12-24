# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, windows close from their title bar (or Command-W), so the
Calendar, Mosaic and Object List windows drop their Close buttons. Mosaic also
drops Clear: the mosaic redraws on every change and closing the window
restores the chart, so Clear only blanked the frames until the next edit.
Load and Save stay, as Save is the only way to export the frame centres and
Load reads a saved mosaic back. Pole precession's Apply draws the pole's
path, so it reads Draw. Each change is under LCLCocoa, so Linux keeps the
buttons as upstream has them."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def source(name: str) -> str:
    return (ROOT / "skychart" / name).read_text(encoding="latin-1")


def cocoa_block(text: str, pattern: str) -> str:
    """The LCLCocoa block whose body matches pattern."""
    for match in re.finditer(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", text, re.S):
        if re.search(pattern, match.group(1)):
            return match.group(1)
    raise AssertionError(f"no LCLCocoa block with {pattern}")


def test_calendar_hides_close() -> None:
    assert "BtnClose.Visible := False;" in cocoa_block(source("pu_calendar.pas"), "BtnClose")


def test_mosaic_hides_close_and_clear_and_keeps_load_and_save() -> None:
    mosaic = source("pu_mosaic.pas")
    block = cocoa_block(mosaic, "ButtonClose.Visible")
    assert "ButtonClose.Visible := False;" in block
    assert "ButtonClear.Visible := False;" in block
    assert "ButtonLoad.Visible" not in block and "ButtonSave.Visible" not in block
    # Load moves to Save's place before Save moves to Close's.
    assert block.index("ButtonLoad.Left := ButtonSave.Left;") < block.index(
        "ButtonSave.Left := ButtonClose.Left;"
    )
    captions = cocoa_block(mosaic, "ButtonLoad.Caption")
    assert "rsLoad + Ellipsis" in captions and "rsSave + Ellipsis" in captions


def test_closing_the_mosaic_stops_a_pending_redraw() -> None:
    """Close used to stop the redraw timer before closing; the title bar must
    too, or a change made just before closing puts the mosaic back."""
    mosaic = source("pu_mosaic.pas")
    start = mosaic.index("procedure Tf_mosaic.FormClose(")
    body = mosaic[start : mosaic.index("\nend;", start)]
    assert "ApplyTimer.Enabled := false;" in cocoa_block(body, "ApplyTimer")


def test_pole_precession_button_reads_draw() -> None:
    block = cocoa_block(source("pu_precession.pas"), "Button1.Caption")
    assert "Button1.Caption := 'Draw';" in block


def test_object_list_is_titled_and_has_no_bottom_bar() -> None:
    main = source("pu_main.pas")
    start = main.index("procedure Tf_main.ListInfo(")
    body = main[start : main.index("\nend;", start)]
    block = cocoa_block(body, "Object List")
    assert re.search(
        r"else\n\s*begin\n(?:\s*//.*\n)*\s*f_info\.Caption := 'Object List';\n"
        r"\s*f_info\.Panel1\.Visible := False;",
        block,
    )


def test_linux_keeps_the_buttons() -> None:
    for form, names in {
        "pu_calendar.lfm": ["BtnClose"],
        "pu_mosaic.lfm": ["ButtonClose", "ButtonClear", "ButtonLoad", "ButtonSave"],
        "pu_info.lfm": ["Button1"],
    }.items():
        text = source(form)
        for name in names:
            assert f"object {name}: TButton" in text
    assert "Caption = 'Apply'" in source("pu_precession.lfm")
