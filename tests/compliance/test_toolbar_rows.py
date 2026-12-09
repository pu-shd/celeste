# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Only the macOS Cocoa build makes the horizontal toolbar rows taller."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COCOA_ONLY = (
    'if [ "$widget" = cocoa ]; then\n'
    '  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/toolbar-tooltips.pas'
)
COCOA = re.compile(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", re.S)


def _source() -> str:
    return (ROOT / "skychart" / "pu_main.pas").read_text(encoding="utf-8", errors="replace")


def _procedure(source: str, name: str) -> str:
    found = re.search(rf"^procedure Tf_main\.{name}[;(]", source, re.M)
    assert found, name
    body = source[found.start() :]
    return body[: body.index("\nend;")]


def test_padding_is_defined_only_on_cocoa() -> None:
    source = _source()
    assert "MacToolbarPadding" not in COCOA.sub("", source)
    assert re.search(r"\{\$ifdef LCLCocoa\}[^{]*MacToolbarPadding = 6;", source)


def test_horizontal_rows_are_taller_only_on_cocoa() -> None:
    body = _procedure(_source(), "ResizeBtn")
    assert "bh := sz;" in COCOA.sub("", body)
    assert any("bh := sz + DoScaleY(MacToolbarPadding);" in b for b in COCOA.findall(body))
    assert "if (ToolBarMain.ButtonHeight <> bh)" in body
    for bar in ("ToolBarMain", "ToolBarObj"):
        assert f"{bar}.ButtonHeight := bh;" in body
        assert f"{bar}.Height := bh + 4;" in body
        assert f"{bar}.ButtonWidth := sz;" in body
    assert "PanelToolBarMain.Height:=bh+4;" in body
    for button in ("BtnRestoreChild", "BtnCloseChild"):
        assert f"{button}.Height:=bh;" in body


def test_vertical_bars_keep_their_width() -> None:
    body = _procedure(_source(), "ResizeBtn")
    for bar in ("ToolBarLeft", "ToolBarRight"):
        assert f"{bar}.ButtonHeight := sz;" in body
        assert f"{bar}.Width := sz + 4;" in body
    assert "PanelLeft.Width := sz + 4;" in body


def test_bars_wrap_instead_of_cutting_buttons_off() -> None:
    source = _source()
    assert "  FitToolbars;" in _procedure(source, "FormResize")
    body = _procedure(source, "FitToolbars")
    # Not Cocoa-only: every system wraps the bars.
    assert not COCOA.search(body)
    assert "ToolBarMain.Wrapable := True;" in body
    assert "ToolBarObj.Wrapable := True;" in body
    assert "ToolBarMain.RowsHeight(ToolBarMain.Width)" in body
    assert "ToolBarObj.RowsHeight(ToolBarObj.Width)" in body
    assert "Bar.ColumnsWidth(Bar.Height)" in body
    assert "FitSideBar(PanelLeft, ToolBarLeft);" in body
    assert "FitSideBar(PanelRight, ToolBarRight);" in body
    # ViewTopPanel calls FormResize, which calls FitToolbars again.
    assert "if FittingToolbars then" in body


def test_main_bar_stays_above_the_object_bar() -> None:
    body = _procedure(_source(), "FitToolbars")
    main = body.index("PanelToolBarMain.Top := 0;")
    obj = body.index("ToolBarObj.Top := PanelTop.Height;")
    assert body.index("PanelTop.DisableAlign;") < main < obj < body.index("PanelTop.EnableAlign;")


def test_native_suite_checks_wrapping_on_every_system() -> None:
    suite = (ROOT / "scripts" / "about-credit.sh").read_text()
    assert suite.index("tests/notices/toolbar-rows.pas") < suite.index(COCOA_ONLY)
    assert suite.count('grep -Fx "PASS: 6 toolbar row and column checks"') == 2
