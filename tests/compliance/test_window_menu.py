# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS the Window menu showed "No object to lock on" whenever no object
was chosen, and Lock chart position sat with the window commands. The lock
item is gone from Window (the chart's menu and the toolbar still lock on an
object) and Lock chart position follows Position in View. These checks
keep the change on macOS, in the main form's LCLCocoa set-up, with the
menu items themselves left in place for Linux."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
FORM = (ROOT / "skychart/pu_main.lfm").read_text(encoding="latin-1")


def test_the_lock_item_is_hidden_and_lock_chart_moves_to_view() -> None:
    move = re.search(
        r"MenuTrack\.Visible := False;\n\s*SubWindow\.Remove\(MenuLockChart\);\n"
        r"\s*SubView\.Insert\(SubView\.IndexOf\(MenuPosition\) \+ 1, MenuLockChart\);",
        MAIN,
    )
    assert move
    # In the LCLCocoa block of the main form's set-up.
    before = MAIN[: move.start()]
    assert before.rfind("{$ifdef LCLCocoa}") > before.rfind("{$endif}")


def test_linux_keeps_the_window_menu() -> None:
    window = FORM[FORM.index("object SubWindow: TMenuItem") :]
    assert "object MenuTrack: TMenuItem" in window[:2000]
    assert "object MenuLockChart: TMenuItem" in window[:2000]
