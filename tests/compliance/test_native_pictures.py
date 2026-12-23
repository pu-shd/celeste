# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Setup > Pictures is laid out with SwiftUI on macOS, over the hidden
Lazarus page. These checks keep the layout and the page in step and keep
the change out of Linux and upstream."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupPictures.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/fu_config_pictures.lfm").read_text(encoding="latin-1")
CODE = (ROOT / "skychart/fu_config_pictures.pas").read_text(encoding="latin-1")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

OBJECTS = set(re.findall(r"^\s*object (\w+): T\w+", PAGE, re.M))
TABS = re.findall(r"^\s*object (\w+): TTabSheet", PAGE, re.M)


def test_every_control_the_layout_names_is_on_the_page() -> None:
    """The bridge reads an unknown name as empty instead of failing, so a
    renamed Lazarus control would leave a blank row or a dead button."""
    names = set(re.findall(r'"([A-Za-z]\w*)"', LAYOUT))
    assert len(names) >= 35
    assert names - OBJECTS == set()


def test_every_tab_is_shown_in_order() -> None:
    """The tab view's selection is the page's tab index, so its tags must
    follow the page's tabs."""
    tags = re.findall(r'label\("(Page\d)"\)\) \}\n\s*\.tag\((\d)\)', LAYOUT)
    assert [name for name, _ in tags] == TABS
    assert [int(tag) for _, tag in tags] == list(range(len(TABS)))
    assert len(TABS) == 4


def test_archive_grid_is_drawn_for_the_page_while_hidden() -> None:
    """The archive grid copies its cells into the settings only in
    OnDrawCell. Behind the SwiftUI view the page never draws, so without an
    off-screen draw a folder or check box change would be lost."""
    draw = re.search(r"procedure Tf_config_pictures\.StringGrid1DrawCell.*?\nend;", CODE, re.S)
    assert draw and "csc.ArchiveDirActive[arow]" in draw.group(0)
    assert "csc.ArchiveDir[arow]" in draw.group(0)
    assert UNIT.count("DrawHiddenRow(Grid, Row);") == 2
    assert "Grid.Canvas.Handle := Bitmap.Canvas.Handle;" in UNIT


def test_preview_is_read_again_while_open() -> None:
    """The page draws its preview from a timer after a slider moves, so the
    window has to read it again rather than keep the first picture."""
    assert 'model.livePicture("Image1")' in LAYOUT
    assert "ImageTimer1" in OBJECTS
    assert re.search(r'case "pictures":\n[^\n]*\n[^\n]*refreshing: true\)', BRIDGE)


def test_pictures_window_uses_the_layout_on_macos_only() -> None:
    block = re.search(
        r"TLiveSettings\.Attach\(ConfigPictures, ConfigPictures\.Panel2, "
        r"ConfigPictures\.Button2Click\);\n(.*?)\{\$endif\}",
        MAIN,
        re.S,
    )
    assert block
    assert (
        "ShowNativeSetup(ConfigPictures, ConfigPictures.f_config_pictures1, 'pictures');"
        in block.group(1)
    )


def test_swift_source_is_built_and_checked() -> None:
    assert "skychart/macos/SetupPictures.swift" in BUILD
    assert "macos/SetupPictures.swift" in MAKEFILE
    assert "skychart/macos/SetupPictures.swift" in SUITE
