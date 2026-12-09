# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Only the macOS Cocoa build makes the horizontal toolbar rows taller."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COCOA = re.compile(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", re.S)


def _source() -> str:
    return (ROOT / "skychart" / "pu_main.pas").read_text(encoding="utf-8", errors="replace")


def _procedure(source: str, name: str) -> str:
    body = source[source.index(f"procedure Tf_main.{name};") :]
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
