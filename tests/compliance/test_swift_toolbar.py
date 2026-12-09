# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""SwiftUI toolbar controls and taller toolbar rows apply only to the macOS Cocoa build."""

from __future__ import annotations

import re
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]
COCOA = re.compile(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", re.S)


@pytest.fixture(scope="module")
def main() -> str:
    return (ROOT / "skychart" / "pu_main.pas").read_text(encoding="utf-8", errors="replace")


def _procedure(source: str, name: str) -> str:
    body = source[source.index(f"procedure Tf_main.{name}") :]
    return body[: body.index("\nend;")]


def _outside_cocoa(text: str) -> str:
    return COCOA.sub("", text)


def test_macos_build_compiles_and_links_the_toolbar_controls() -> None:
    script = (ROOT / "scripts" / "swift-settings.sh").read_text()
    makefile = (ROOT / "skychart" / "Makefile.in").read_text()
    assert '"$project_root/skychart/macos/Toolbar.swift"' in script
    target = re.search(r"^\$\(swift_settings_object\):(.*)$", makefile, re.M)
    assert target and "macos/Toolbar.swift" in target.group(1)
    cdc = re.search(r"^cdc\$\(EXEEXT\):(.*)$", makefile, re.M)
    assert cdc and "cu_swift_toolbar.pas" in cdc.group(1)


def test_toolbar_unit_is_used_only_on_cocoa(main: str) -> None:
    assert "{$ifdef LCLCocoa}cu_swift_toolbar,{$endif}" in main
    outside = _outside_cocoa(main)
    for name in ("cu_swift_toolbar", "SwiftToolbar"):
        assert name not in outside, name


def test_other_systems_keep_the_pascal_toolbar_controls(main: str) -> None:
    body = _procedure(main, "InitToolBar")
    plain = _outside_cocoa(body)
    assert "SearchControl := quicksearch;" in plain
    assert "TimeStepControl := TimeValPanel;" in plain
    assert "TimeUnitControl := TimeU;" in plain
    for control, number in (
        ("SearchControl", 102),
        ("TimeStepControl", 103),
        ("TimeUnitControl", 104),
    ):
        assert re.search(rf"AddOtherControl\({control}, [^;]*\b{number}\);", plain), control


def test_swiftui_hosts_take_the_toolbar_row_height(main: str) -> None:
    blocks = COCOA.findall(_procedure(main, "ResizeBtn"))
    assert any("SwiftToolbar.SetRowHeight(bh);" in block for block in blocks)


def test_hosts_take_the_names_the_toolbar_editor_looks_up(main: str) -> None:
    body = _procedure(main, "CreateSwiftToolbar")
    assert "quicksearch.Name," in body
    assert "TimeValPanel.Name, TimeU.Name," in body
    editor = (ROOT / "skychart" / "pu_edittoolbar.pas").read_text(errors="replace")
    # LoadToolbar matches saved items such as 102;quicksearch by component name.
    assert "if editControl[k].Name = nam then" in editor


def test_pascal_values_are_pushed_to_swiftui(main: str) -> None:
    pushes = {
        "quicksearchTop": "SetHistory(quicksearch.Items)",
        "EditTimeValChange": "SetTimeStep(TimeVal.Position)",
        "TimeUChange": "SetTimeUnits(TimeU.Items, TimeU.ItemIndex)",
        "SetLang": "SetTimeUnits(TimeU.Items, TimeU.ItemIndex)",
        "ImageSetFocus": "EndStepEditing",
    }
    for procedure, call in pushes.items():
        blocks = COCOA.findall(_procedure(main, procedure))
        assert any(f"SwiftToolbar.{call}" in block for block in blocks), procedure
    assert "FreeAndNil(SwiftToolbar);" in COCOA.findall(_procedure(main, "FormDestroy"))[0]


def test_native_suite_runs_the_toolbar_checks_with_and_without_swift() -> None:
    suite = (ROOT / "scripts" / "about-credit.sh").read_text()
    assert "tests/icons/ToolbarModelTests.swift" in suite
    assert '"$binary_root/toolbar-model"' in suite
    assert suite.count("tests/notices/swift-toolbar.pas") == 2
    assert "PASS: without the Swift object the Pascal toolbar controls stay" in suite
    assert "PASS: SwiftUI toolbar controls stay attached and reach Pascal" in suite
