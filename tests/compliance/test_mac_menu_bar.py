# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS the menu bar is the app's only menu, so View > Toolbar > Main
menu (and Control-Shift-M), which set the form's menu to nil, emptied the
Mac menu bar with no visible way back. A NoMenu key in skychart.ini did the
same at startup. These checks keep the option hidden and inert on macOS
while Linux keeps it."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")


def _procedure(name: str) -> str:
    start = MAIN.index(f"procedure Tf_main.{name}")
    return MAIN[start : MAIN.index("\nend;\n", start)]


def test_the_option_is_hidden_on_macos() -> None:
    assert re.search(r"// The Mac menu bar.*?\n\s*ViewMainMenu\.Visible := False;", MAIN, re.S)


def test_the_option_and_its_shortcut_do_nothing_on_macos() -> None:
    body = _procedure("ViewMainMenuExecute")
    # The Control-Shift-M key runs the same action.
    assert body.index("{$ifdef LCLCocoa}") < body.index("Exit;") < body.index("menu:=nil")


def test_a_saved_no_menu_is_ignored_on_macos() -> None:
    read = MAIN.index("NoMenu := ReadBool(section, 'NoMenu', false);")
    assert "{$ifdef LCLCocoa}\n        NoMenu := False;" in MAIN[read : read + 200]
