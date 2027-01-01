# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""View > Clock, the Update menu's GRS item and View > Tool box on macOS.

QA found the Clock a red-on-black tool window under a light title bar, its
proportional digits shifting as the seconds changed. On macOS it is now a
SwiftUI window in the system style (macos/ClockFace.swift) with monospaced
digits. QA also found "Jupiter GRS longitude:" in the Update menu, its colon
borrowed from Solar System's label, and View > Tool box > All configuration
options, upstream's panel of settings that macOS keeps in Settings and the
Chart menu. Other systems keep upstream's clock and menus.
"""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKYCHART = ROOT / "skychart"


def source(name: str) -> str:
    return (SKYCHART / name).read_text(encoding="utf-8", errors="replace")


def body(text: str, header: str) -> str:
    start = text.index(header)
    return text[start : text.index("\nend;\n", start)]


def test_clock_is_a_swiftui_window_on_macos() -> None:
    unit = source("pu_clock.pas")
    create = body(unit, "procedure Tf_clock.FormCreate(")
    assert "ShowNative;" in create[create.index("{$ifdef LCLCocoa}") :]
    cocoa = body(unit, "procedure Tf_clock.ShowNative;")
    assert "BorderStyle := bsSingle;" in cocoa
    assert "Panel1.Visible := False;" in cocoa
    # The form's black showed through, leaving an empty black window.
    assert "Color := clDefault;" in cocoa
    assert "ShowNativeSetup(Self, Holder, 'clock', rsClock, Self);" in cocoa
    assert "{$ifdef LCLCocoa}cu_native_setup,{$endif}" in unit


def test_clock_layout_has_steady_digits() -> None:
    swift = source("macos/ClockFace.swift")
    assert "monospacedDigitSystemFont" in swift
    for name in ("Label1", "Label6", "clock1", "clock6"):
        assert f'"{name}"' in swift
    native = source("macos/NativeSetup.swift")
    case = native[native.index('case "clock":') :]
    assert "ClockFace(model: model)" in case[:200] and "refreshing: true" in case[:200]


def test_clock_layout_is_built() -> None:
    assert "macos/ClockFace.swift" in source("Makefile.in")
    for script in ("swift-settings.sh", "about-credit.sh"):
        assert "ClockFace.swift" in (ROOT / "scripts" / script).read_text(), script


def test_grs_menu_item_has_no_colon_on_macos() -> None:
    """The caption is shared with Solar System's label, whose colon showed in the menu."""
    main = source("pu_main.pas")
    at = main.index("MenuUpdGrs.Caption := rsJupiterGRSLo;")
    cocoa = main[at : main.index("{$endif}", at)]
    assert "{$ifdef LCLCocoa}" in cocoa
    assert "MenuUpdGrs.Caption := 'Update Jupiter GRS Longitude';" in cocoa


def test_all_configuration_options_is_hidden_on_macos() -> None:
    main = source("pu_main.pas")
    at = main.index("MenuToolbox9.Visible := False;")
    assert "MenuToolbox9.ShortCut := 0;" in main[at : at + 80]
    before = main[:at]
    assert before.rindex("{$ifdef LCLCocoa}") > before.rindex("{$endif}")
