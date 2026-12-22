# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Setup > Observatory is laid out with SwiftUI on macOS, over the hidden
Lazarus page, like Setup > Date / time. These checks keep the layout and the
page in step and keep the change out of Linux and upstream."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupObservatory.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/fu_config_observatory.lfm").read_text(encoding="latin-1")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")


def test_every_control_the_layout_names_is_on_the_page() -> None:
    """The bridge reads an unknown name as empty instead of failing, so a
    renamed Lazarus control would leave a blank row. Every plain string in
    the layout is a control name."""
    names = set(re.findall(r'"(\w+)"', LAYOUT))
    assert len(names) >= 45
    objects = set(re.findall(r"^\s*object (\w+): T\w+", PAGE, re.M))
    assert names - objects == set()


def test_observatory_window_uses_the_layout_on_macos_only() -> None:
    block = re.search(
        r"TLiveSettings\.Attach\(ConfigObservatory, ConfigObservatory\.Panel1,\n"
        r".*?\n(.*?)\{\$endif\}",
        MAIN,
        re.S,
    )
    assert block and (
        "ShowNativeSetup(ConfigObservatory, ConfigObservatory.f_config_observatory1, "
        "'observatory');" in block.group(1)
    )
    assert 'case "observatory":' in BRIDGE


def test_swift_source_is_built_and_checked() -> None:
    assert "skychart/macos/SetupObservatory.swift" in BUILD
    assert "macos/SetupObservatory.swift" in MAKEFILE
    assert "skychart/macos/SetupObservatory.swift" in SUITE


def test_fields_apply_as_leaving_them_does() -> None:
    """Latitude and longitude apply on OnExit, not OnChange: without it a
    typed latitude or a click on the map would not move the observatory."""
    assert "TExitAccess(C).OnExit(C);" in UNIT
    for name in ("latdeg", "latmin", "latsec", "longdeg", "longmin", "longsec"):
        block = re.search(rf"object {name}: T\w+.*?\n\s*end\n", PAGE, re.S)
        assert block and "OnExit = " in block.group(0)


def test_map_shows_the_page_picture_and_moves_the_observatory() -> None:
    """The map is the page's own picture (offline, and Load still changes
    it); a click sets the hemisphere before the degrees, as the page reads
    the sign from it."""
    assert 'model.picture("ZoomImage1")' in LAYOUT
    assert "@objc(pictureOf:) func picture(of name: String) -> Data" in BRIDGE
    assert "function pictureOf(Name: NSString): NSData; message 'pictureOf:';" in UNIT
    pick = re.search(r"private static func set\(.*?\n    \}", LAYOUT, re.S)
    assert pick
    body = pick.group(0)
    assert body.index("setIndex") < body.index("setText")
    # Pictures are large: read once per showing, and again after a button.
    assert "model.forgetPictures()" in BRIDGE
