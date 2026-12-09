# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Toolbar buttons draw SwiftUI's on, disabled and inactive states only on macOS."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COCOA = re.compile(r"\{\$ifdef LCLcocoa\}(.*?)\{\$endif\}", re.S | re.I)


def _read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8", errors="replace")


def _swift_selectors(source: str) -> set[str]:
    """Objective-C selectors of the @objc static members of a Swift file."""
    selectors = set(re.findall(r"@objc static var (\w+)", source))
    for name, parameters in re.findall(
        r"@objc static func (\w+)\((.*?)\)\s*(?:->|\{)", source, re.S
    ):
        labels = [p.split(":")[0].split()[0] for p in parameters.split(",") if p.strip()]
        if not labels:
            selectors.add(name)
            continue
        first = labels[0]
        head = name if first == "_" else f"{name}With{first[0].upper()}{first[1:]}"
        selectors.add(head + ":" + "".join(f"{label}:" for label in labels[1:]))
    return selectors


def test_editor_creates_celeste_buttons() -> None:
    source = _read("skychart/pu_edittoolbar.pas")
    assert source.count("b := TCelesteToolButton.Create(editbar[p]);") == 1
    # Only the separator and the divider stay plain TToolButtons.
    plain = [m.end() for m in re.finditer(r"b := TToolButton\.Create\(editbar\[p\]\);", source)]
    assert len(plain) == 2
    assert [re.search(r"b\.Style := (\w+);", source[end:]).group(1) for end in plain] == [  # type: ignore[union-attr]
        "tbsSeparator",
        "tbsDivider",
    ]
    assert re.search(r"uses\b[^;]*\bcu_toolbar;", source)


def test_button_states_are_cocoa_only() -> None:
    source = _read("skychart/cu_toolbar.pas")
    outside = COCOA.sub("", source)
    assert "TCelesteToolButton = class(TToolButton)" in outside
    for name in ("GetCurrentIcon", "GetButtonDrawDetail", "Paint", "SymbolButtonLook"):
        assert name not in outside.split("TCelesteToolButton = class(TToolButton)")[1], name
    cocoa = "".join(COCOA.findall(source))
    assert "procedure GetCurrentIcon(" in cocoa
    assert "function GetButtonDrawDetail: TThemedElementDetails; override;" in cocoa
    assert "NSWindowDidBecomeKeyNotification" in cocoa
    assert "NSWindowDidResignKeyNotification" in cocoa
    assert "RegisterClasses([TCelesteToolBar, TCelesteToolButton]);" in source


def test_pascal_selectors_match_the_swift_renderer() -> None:
    pascal = _read("skychart/cu_sf_symbols.pas")
    declared = set(re.findall(r"message '([A-Za-z:]+)';", pascal))
    assert {
        "available",
        "pngDataWithIndex:pixels:light:state:",
        "drawBackground:x:y:width:height:kind:dark:",
    } <= declared
    assert declared <= _swift_selectors(_read("skychart/macos/Symbols.swift"))


def test_pascal_enums_match_the_swift_raw_values() -> None:
    pascal = _read("skychart/cu_sf_symbols.pas")
    swift = _read("skychart/macos/Symbols.swift")
    backgrounds = re.search(r"TSymbolBackground = \(([^)]*)\);", pascal)
    assert backgrounds
    names = [n.strip() for n in backgrounds.group(1).split(",")]
    assert names[0] == "sbNone"
    swift_cases = re.search(r"enum Background: Int \{(.*?)\n    \}", swift, re.S)
    assert swift_cases
    values = dict(re.findall(r"case (\w+) = (\d+)", swift_cases.group(1)))
    expected = ["selected", "selectedDisabled", "selectedInactive", "hover", "pressed"]
    assert [n[2:3].lower() + n[3:] for n in names[1:]] == expected
    assert [int(values[n]) for n in expected] == list(range(1, len(expected) + 1))
    states = re.search(r"enum IconState: Int \{(.*?)\n    \}", swift, re.S)
    assert states
    state_values = dict(re.findall(r"case (\w+) = (\d+)", states.group(1)))
    assert "SwiftStates: array[TSymbolState] of NSInteger = (1, 2);" in pascal
    assert re.search(r"TSymbolState = \(ssSelected, ssFaded\);", pascal)
    assert (state_values["selected"], state_values["faded"]) == ("1", "2")


def test_native_suite_runs_the_state_test_with_and_without_swift() -> None:
    script = _read("scripts/about-credit.sh")
    assert script.count("tests/notices/toolbar-states.pas") == 2
    assert "PASS: without the Swift renderer toolbar buttons keep the Lazarus states" in script
    assert "PASS: [0-9]+ toolbar button state checks with SF Symbols" in script
