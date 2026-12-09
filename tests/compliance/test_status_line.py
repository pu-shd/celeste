# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""The macOS status bar shows one line, clear of the window's rounded corners."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="utf-8", errors="replace")


def _body(name: str) -> str:
    match = re.search(rf"\nprocedure Tf_main\.{name}\b.*?\nend;\n", MAIN, re.S)
    assert match, name
    return match.group(0)


def test_cocoa_status_bar_is_one_inset_line() -> None:
    fonts = _body("InitFonts")
    cocoa, other = fonts.split("{$else}")
    assert "PanelBottom.Height := ts.cy + 2 * StatusLinePadding;" in cocoa
    assert "LPanels0.BorderSpacing.Left := StatusCornerInset;" in cocoa
    assert "LPanels1.BorderSpacing.Right := StatusCornerInset;" in cocoa
    assert "P0L1.Layout := tlCenter;" in cocoa and "P1L1.Layout := tlCenter;" in cocoa
    # Linux and Windows keep the two-line bar.
    assert "PanelBottom.Height := 2 * ts.cy + 4;" in other


def test_captions_join_lines_only_on_cocoa() -> None:
    for name, label, text in (("SetLPanel0", "P0L1", "txt"), ("SetLPanel1", "P1L1", "StatusText1")):
        body = _body(name)
        assert (
            f"{{$ifdef LCLCocoa}}\n  {label}.Caption := OneLineStatus({text});\n"
            f"  {{$else}}\n  {label}.Caption := {text};\n  {{$endif}}"
        ) in body, name
    assert "StatusText0 := txt;" in _body("SetLPanel0")


def test_copy_and_server_commands_keep_both_lines() -> None:
    assert "Clipboard.SetTextBuf(PChar(StatusText1));" in _body("StatusCopyClick")
    assert "6: Result := msgOK + blank + StatusText1;" in MAIN
    assert "7: Result := msgOK + blank + StatusText0;" in MAIN
    assert not re.search(r"(Result|SetTextBuf).*P[01]L1\.Caption", MAIN)


def test_status_line_unit_is_cocoa_only() -> None:
    assert "{$ifdef LCLCocoa}cu_swift_toolbar, cu_status_line,{$endif}" in MAIN
