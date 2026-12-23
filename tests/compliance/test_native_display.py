# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Setup > Display is laid out with SwiftUI on macOS, over the hidden
Lazarus page, its ten tabs as a sidebar. These checks keep the layout and
the page in step and keep the change out of Linux and upstream."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupDisplay.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/fu_config_display.lfm").read_text(encoding="latin-1")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

OBJECTS = set(re.findall(r"^\s*object (\w+): T\w+", PAGE, re.M))
TABS = re.findall(r"^\s*object (\w+): TTabSheet", PAGE, re.M)
# Quoted text in the layout that is not a control's name: SF Symbols, the
# deep-sky types and the prefixes the layout joins them to, and the Label
# prefix of the B-V bounds.
NOT_NAMES = set(
    "star paintpalette grid scribble textformat circle rectangle "
    "Ast OCl GCl PNe DN EN RN SN Gxy GxyCl Q GL NE shp lbl chkFill Label".split()
)


def test_every_control_the_layout_names_is_on_the_page() -> None:
    """The bridge reads an unknown name as empty instead of failing, so a
    renamed Lazarus control would leave a blank row or a dead swatch."""
    names = set(re.findall(r'"([A-Za-z]\w*)"', LAYOUT)) - NOT_NAMES
    assert len(names) >= 150
    assert names - OBJECTS == set()
    # Names built from parts.
    for kind in ("Ast", "OCl", "Gxy", "NE"):
        assert {f"shp{kind}", f"lbl{kind}", f"chkFill{kind}"} <= OBJECTS
    assert {f"Shape{n}" for n in range(1, 8)} | {f"Shape{n}" for n in range(18, 25)} <= OBJECTS
    assert {f"Label{n}" for n in range(181, 187)} <= OBJECTS


def test_every_tab_is_in_the_sidebar_in_order() -> None:
    """The sidebar's selection is the page's tab index, so its order must be
    the page's."""
    sidebar = re.findall(r'\("(Page\w+)", "[\w.]+"\)', LAYOUT)
    assert sidebar == TABS
    assert len(TABS) == 10


def test_swatches_open_the_page_color_dialog() -> None:
    """A swatch click runs the shape's mouse handler, which opens the color
    dialog and applies the page's rules."""
    assert "ShapeMouseUp" in PAGE and "labelcolorMouseUp" in PAGE
    assert "OnMouseUp(C, mbLeft, [], Width div 2, Height div 2)" in UNIT
    assert "@objc(colorOf:)" in BRIDGE and "message 'colorOf:'" in UNIT


def test_display_window_uses_the_layout_on_macos_only() -> None:
    block = re.search(
        r"TLiveSettings\.Attach\(ConfigDisplay, ConfigDisplay\.Panel1, "
        r"ConfigDisplay\.Button4Click\);\n(.*?)\{\$endif\}",
        MAIN,
        re.S,
    )
    assert block
    assert "ShowNativeSetup(ConfigDisplay, ConfigDisplay.f_config_display1, 'display');" in (
        block.group(1)
    )
    assert 'case "display":' in BRIDGE


def test_swift_source_is_built_and_checked() -> None:
    assert "skychart/macos/SetupDisplay.swift" in BUILD
    assert "macos/SetupDisplay.swift" in MAKEFILE
    assert "skychart/macos/SetupDisplay.swift" in SUITE
