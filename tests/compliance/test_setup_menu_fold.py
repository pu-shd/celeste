# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS the Setup menu is folded into the Chart menu: "Setup" is not a
Mac menu name, and its windows set up the chart. Linux keeps Setup, so the
move happens at run time under LCLCocoa and the form file stays upstream's."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
FORM = (ROOT / "skychart/pu_main.lfm").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")

WINDOWS = [
    "MenuDateConfig",
    "MenuObsConfig",
    "MenuChartConfig",
    "MenuCatalogConfig",
    "MenuSolsysConfig",
    "MenuDisplayConfig",
    "MenuPictureConfig",
    "MenuInternetConfig",
    "MenuCalendarConfig",
]


def cocoa_form_create() -> str:
    """The Cocoa block of FormCreate that tidies the menus."""
    start = MAIN.index("procedure Tf_main.FormCreate(Sender: TObject);")
    body = MAIN[start : MAIN.index("\nprocedure ", start + 1)]
    anchor = body.index("MenuResetLanguage.Visible := False;")
    begin = body.rindex("{$ifdef LCLCocoa}", 0, anchor)
    block = body[begin : body.index("{$endif}", anchor)]
    assert "{$else}" not in block
    assert "SubSetup.Visible := False;" in block
    return block


def test_setup_windows_end_the_chart_menu_in_upstream_order() -> None:
    """The window items move, in Setup's order, after a separator at the
    end of Chart; moving the items keeps their actions and captions."""
    block = cocoa_form_create()
    moved = re.search(r"for MacMenu in \[(.*?)\] do", block, re.S)
    assert moved
    assert [n.strip() for n in moved.group(1).split(",")] == WINDOWS
    assert "SubSetup.Remove(MacMenu);\n      SubChart.Add(MacMenu);" in block
    upstream = re.findall(r"object (Menu\w+Config): TMenuItem", FORM)
    assert [n for n in upstream if n in WINDOWS] == WINDOWS


def test_manage_tool_box_script_joins_the_tool_boxes() -> None:
    block = cocoa_form_create()
    assert "SubSetup.Remove(MenuToolboxConfig);\n    SubToolbox.Add(MenuToolboxConfig);" in block


def test_every_shown_setup_item_has_a_new_home() -> None:
    """Setup is hidden only once nothing visible is left in it: each of its
    items is moved, or hidden in the same Cocoa block. Separators (N<n>)
    show nothing on their own."""
    block = cocoa_form_create()
    setup = FORM[FORM.index("object SubSetup: TMenuItem") : FORM.index("object SubView: TMenuItem")]
    for name in re.findall(r"object (\w+): TMenuItem", setup)[1:]:
        if re.fullmatch(r"N\d+", name):
            continue
        assert (
            f"{name}.Visible := False;" in block
            or f"SubSetup.Remove({name});" in block
            or name in WINDOWS
        ), name


def test_upstream_form_keeps_the_setup_menu() -> None:
    assert "object SubSetup: TMenuItem\n      Caption = '&Setup'" in FORM
    assert "object MenuDateConfig: TMenuItem\n        Action = SetupTime" in FORM


def test_date_and_time_is_named_in_mac_title_case() -> None:
    assert "rsDateAndTime = 'Date & Time';" in UNIT
    set_lang = re.search(
        r"SetupTime\.hint := rsSetDateAndTi;\n  \{\$ifdef LCLCocoa\}\n(.*?)\{\$endif\}", MAIN, re.S
    )
    assert set_lang
    assert "StringReplace(rsDateAndTime, '&', '&&', [rfReplaceAll])" in set_lang.group(1)
