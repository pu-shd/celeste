# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""macOS doesn't ask new users to pick a toolbar layout.

Upstream shows a Layout selection window on first use, and again for an
older profile. On macOS the native toolbar is built around the standard
layout (SetNativeToolbarCatalog), so QA asked that the prompt never appear:
a new profile gets the standard layout and an upgrade keeps its own. Linux
keeps the prompt.
"""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def select_layout() -> str:
    main = (ROOT / "skychart" / "pu_main.pas").read_text(encoding="utf-8", errors="replace")
    start = main.index("procedure Tf_main.SelectLayout(allowcancel: boolean=false);")
    return main[start : main.index("\nend;\n", start)]


def test_macos_skips_the_layout_prompt() -> None:
    body = select_layout()
    cocoa = body[body.index("{$ifdef LCLCocoa}") : body.index("{$else}")]
    assert "if allowcancel then exit;" in cocoa
    assert "choice := mrYes;" in cocoa
    assert "f_selectlayout" not in cocoa


def test_linux_still_asks() -> None:
    body = select_layout()
    other = body[body.index("{$else}") : body.index("{$endif}")]
    assert "f_selectlayout.ShowModal;" in other
    assert "choice := f_selectlayout.ModalResult;" in other
    assert "if choice=mrYes then begin" in body
    assert "else if choice=mrNo then begin" in body
