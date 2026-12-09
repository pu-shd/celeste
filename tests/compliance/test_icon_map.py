# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""The SF Symbols icon map must cover every theme icon and match the source."""

from __future__ import annotations

import re
from collections import Counter
from pathlib import Path

import pytest
from PIL import Image

from tools.icons.icon_hints import ICON_COUNT, icon_text, resolve, tooltip_cell
from tools.icons.icon_map import (
    FITS,
    MAP_PATH,
    ROOT,
    SWIFT_MAP_PATH,
    Row,
    load_rows,
    parse_row,
    swift_map,
    theme_names,
)
from tools.icons.review_sheets import contact_sheet

CONTACT_SHEET = MAP_PATH.with_name("sf-symbols-icon-contact-sheet.png")


@pytest.fixture(scope="module")
def rows() -> list[Row]:
    return load_rows()


@pytest.fixture(scope="module")
def texts() -> dict[int, list[str]]:
    return icon_text(ROOT)


def test_table_lists_every_theme_icon_once_in_order(rows: list[Row]) -> None:
    assert [row.index for row in rows] == list(range(ICON_COUNT))


def test_theme_names_match_the_icon_index_file(rows: list[Row]) -> None:
    names = theme_names()
    assert len(names) == ICON_COUNT
    assert {row.index: row.theme for row in rows} == names


def test_tooltip_column_matches_the_source(rows: list[Row], texts: dict[int, list[str]]) -> None:
    stale = {
        r.index: (r.tooltip, tooltip_cell(texts[r.index]))
        for r in rows
        if r.tooltip != tooltip_cell(texts[r.index])
    }
    assert not stale, "run: .venv/bin/python -m tools.icons.icon_map --write"


def test_fit_decides_whether_a_symbol_is_named(rows: list[Row]) -> None:
    for row in rows:
        assert row.fit in FITS, row
        named = row.fit in ("Exact", "Close")
        assert (row.symbol is not None) == named, row
        assert (row.min_macos is not None) == named, row
        assert re.fullmatch(r"[a-z0-9]+(\.[a-z0-9]+)*", row.symbol or "a"), row


def test_no_symbol_needs_more_than_macos_13(rows: list[Row]) -> None:
    versions = [tuple(int(p) for p in r.min_macos.split(".")) for r in rows if r.min_macos]
    assert max(versions) <= (13, 0)


def test_summary_counts_match_the_table(rows: list[Row]) -> None:
    counts = Counter(row.fit for row in rows)
    summary = dict(
        re.findall(r"^\| (Exact|Close|Custom|Not needed) \| (\d+) \|", MAP_PATH.read_text(), re.M)
    )
    assert {fit: int(n) for fit, n in summary.items()} == {fit: counts[fit] for fit in FITS}


def test_rows_round_trip(rows: list[Row]) -> None:
    for row in rows:
        assert parse_row(row.render()) == row


def test_resolve_handles_format_ellipsis_and_unknown_names() -> None:
    strings = {"rslockon": "Lock on %s", "rssetup": "Setup"}
    assert resolve("Format(rsLockOn, [sc.cfgsc.Trackname])", strings) == "Lock on <object>"
    assert resolve("accel + rsSetup + Ellipsis", strings) == "Setup…"
    assert resolve("rsSetup + ' / x'", strings) == "Setup / x"
    assert resolve("SomeVariable", strings) is None


def test_icons_found_through_code_paths(texts: dict[int, list[str]]) -> None:
    # GetBitmap assigns 121 and 122 to the chart window buttons.
    assert texts[121] == ["Close chart"]
    assert texts[122] == ["Cascade"]
    # One button cycles through the three star drawing modes.
    assert texts[117] == texts[118] == texts[119] == ["Change Drawing Mode"]
    # AddOtherControl registers the FOV toolbar with icon 32.
    assert texts[32] == ["FOV bar"]
    # SetMenu2's number is a settings page tag, not an icon, so 34 stays unused.
    assert texts[34] == []


def test_lcl_short_and_long_hints_are_split(texts: dict[int, list[str]]) -> None:
    assert all("|" not in text for values in texts.values() for text in values)
    assert texts[0][:2] == ["New", "Create a new chart"]


def test_contact_sheet_layout_and_committed_copy() -> None:
    sheet = contact_sheet()
    assert sheet.size == (17 * 104, 8 * 116)
    with Image.open(CONTACT_SHEET) as committed:
        assert committed.size == sheet.size
    assert Path(f"{CONTACT_SHEET}.license").is_file()


def test_swift_symbol_map_is_generated_from_the_table(rows: list[Row]) -> None:
    assert SWIFT_MAP_PATH.read_text() == swift_map(rows), (
        "run: .venv/bin/python -m tools.icons.icon_map --write"
    )
    named = {r.index for r in rows if r.fit in ("Exact", "Close")}
    assert (
        set(map(int, re.findall(r"^        (\d+): \"", SWIFT_MAP_PATH.read_text(), re.M))) == named
    )


def test_macos_build_compiles_the_symbol_renderer() -> None:
    script = (ROOT / "scripts" / "swift-settings.sh").read_text()
    makefile = (ROOT / "skychart" / "Makefile.in").read_text()
    for name in ("Settings.swift", "Symbols.swift", "SymbolMap.swift", "CustomSymbols.swift"):
        assert f"skychart/macos/{name}" in script
        assert f"macos/{name}" in makefile


def _procedure(source: str, name: str) -> str:
    body = source[source.index(f"procedure Tf_main.{name}") :]
    return body[: body.index("\nend;")]


def test_symbols_apply_only_on_cocoa_after_the_png_theme_loads() -> None:
    source = (ROOT / "skychart" / "pu_main.pas").read_text(encoding="utf-8", errors="replace")
    # At startup LoadTheme is skipped and the lists hold the form's PNGs, so SetTheme
    # draws the symbols, after any theme reload.
    body = _procedure(source, "SetTheme")
    reload = body.index("LoadTheme(cfgm.ThemeName)")
    block = re.search(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", body[reload:], re.S)
    assert block, "ApplySFSymbols must sit in a LCLCocoa block after the theme loads"
    calls = re.findall(r"ApplySFSymbols\((Img\d+(?:Day|Night)), (True|False)\)", block.group(1))
    assert sorted(calls) == sorted(
        (f"Img{size}{tone}", "True" if tone == "Night" else "False")
        for size in (16, 22, 32)
        for tone in ("Day", "Night")
    )
    assert source.count("ApplySFSymbols(") == 6
    # A theme reload puts the PNGs back, so the symbols must be drawn again.
    load = _procedure(source, "LoadTheme")
    assert re.search(r"\{\$ifdef LCLCocoa\}\s*//[^\n]*\n\s*SymbolsApplied := False;", load)


def test_png_theme_keeps_every_icon_for_other_systems() -> None:
    theme = ROOT / "tools" / "data" / "Themes" / "default"
    for tone in ("daylight", "night-vision"):
        for size in ("16x16", "22x22", "32x32"):
            folder = theme / tone / size
            assert {p.name for p in folder.glob("i*.png")} == {
                f"i{i}.png" for i in range(ICON_COUNT)
            }, folder
