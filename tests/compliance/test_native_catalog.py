# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Setup > Catalog is laid out with SwiftUI on macOS, over the hidden
Lazarus page. Its grids become lists whose controls click the grid's cells,
so the page's own rules apply. These checks keep the layout and the page in
step and keep the change out of Linux and upstream."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupCatalog.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/fu_config_catalog.lfm").read_text(encoding="latin-1")
CODE = (ROOT / "skychart/fu_config_catalog.pas").read_text(encoding="latin-1")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

OBJECTS = set(re.findall(r"^\s*object (\w+): T\w+", PAGE, re.M))
# Text the layout shows or compares that is not a control's name.
NOT_NAMES = {"N", "Choose", "Gaia Catalog", "LabelDownload"}


def test_every_control_the_layout_names_is_on_the_page() -> None:
    """The bridge reads an unknown name as empty instead of failing, so a
    renamed Lazarus control would leave a blank list or a dead button."""
    names = set(re.findall(r'"([A-Za-z]\w*)"', LAYOUT)) - NOT_NAMES
    names -= {"plus", "minus", "chevron", "arrow", "paintpalette"}
    assert len(names) >= 30
    assert names - OBJECTS == set()
    assert '"fw\\(field)"' in LAYOUT
    assert {f"fw{n}" for n in range(11)} <= OBJECTS


def test_legacy_tabs_are_left_out() -> None:
    """Other software and Obsolete stars are not shown on macOS; the page
    keeps them, hidden with the rest of the page, for Linux and upstream."""
    for page in ("Page4", "Page5"):
        assert page in OBJECTS
        assert f'"{page}"' not in LAYOUT
    for shown in ("Page1", "Page1a", "Page1b"):
        assert f'model.label("{shown}")' in LAYOUT


def test_catalog_columns_match_the_page() -> None:
    """The list reads cells by column; ShowGCat fills them in this order."""
    columns = {
        "state": 0,
        "name": 1,
        "minimum": 2,
        "maximum": 3,
        "path": 4,
        "choose": 5,
        "color": 6,
        "refresh": 7,
        "shortName": 11,
    }
    for name, column in columns.items():
        assert f"static let {name} = {column}" in LAYOUT
    assert "g.cells[11, i] := ccat.GCatLst[j].shortname;" in CODE
    assert "g.cells[4, i] := systoutf8(ccat.GCatLst[j].path);" in CODE
    # A click cycles off, on and search only; built-in rows only toggle.
    assert "TStringGrid(sender).Cells[col, row] := '2'" in CODE
    for grid in ("Star", "Var", "Dbl", "Neb", "Lin"):
        assert f"CatalogGrid{grid}" in OBJECTS and f"TabSheetGcat{grid}" in OBJECTS


def test_catalog_window_uses_the_layout_on_macos_only() -> None:
    block = re.search(
        r"TLiveSettings\.Attach\(ConfigCatalog, ConfigCatalog\.Panel1, "
        r"ConfigCatalog\.Button2Click\);\n(.*?)\{\$endif\}",
        MAIN,
        re.S,
    )
    assert block
    assert "ShowNativeSetup(ConfigCatalog, ConfigCatalog.f_config_catalog1, 'catalog');" in (
        block.group(1)
    )
    assert 'case "catalog":' in BRIDGE


def test_bridge_reaches_string_grids() -> None:
    """Lists read rows and cells, set cells through the page's validation
    and click cells through its mouse handlers."""
    for selector in (
        "rowsOf:",
        "cellOf:column:row:",
        "setCell:of:column:row:",
        "pressCell:column:row:",
        "pickListOf:column:",
    ):
        assert f"@objc({selector})" in BRIDGE
        assert f"message '{selector}'" in UNIT
    assert "Grid.OnValidateEntry(Grid, Col, Row, Old, New);" in UNIT
    assert "Grid.OnMouseUp(Grid, mbLeft, [], X, Y);" in UNIT
    assert "Grid.TopRow := Row;" in UNIT


def test_swift_source_is_built_and_checked() -> None:
    assert "skychart/macos/SetupCatalog.swift" in BUILD
    assert "macos/SetupCatalog.swift" in MAKEFILE
    assert "skychart/macos/SetupCatalog.swift" in SUITE
