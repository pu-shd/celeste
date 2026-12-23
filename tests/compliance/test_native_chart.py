# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Setup > Chart, coordinates is laid out with SwiftUI on macOS, over the
hidden Lazarus page, and named Chart Features there. These checks keep the
layout and the page in step and keep the change out of Linux and upstream."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupChart.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
PAGE = (ROOT / "skychart/fu_config_chart.lfm").read_text(encoding="latin-1")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

# Controls the tables name by field of vision, as the page numbers them.
BY_FIELD = (
    [f"fw{n}" for n in range(10)]
    + [f"fv{n}" for n in range(11)]
    + [f"ComboBox{n}" for n in range(1, 12)]
    + [f"fsmag{n}" for n in range(10)]
    + [f"fmag{n}" for n in range(10)]
    + [f"fdim{n}" for n in range(10)]
    + [f"RaDec{n}" for n in range(1, 23)]
)


def test_every_control_the_layout_names_is_on_the_page() -> None:
    """The bridge reads an unknown name as empty instead of failing, so a
    renamed Lazarus control would leave a blank row or table cell."""
    names = set(re.findall(r'"([A-Za-z]\w*)"', LAYOUT)) - {"fmag", "fdim"}
    assert len(names) >= 40
    objects = set(re.findall(r"^\s*object (\w+): T\w+", PAGE, re.M))
    assert names - objects == set()
    assert set(BY_FIELD) - objects == set()
    for pattern in ('"fw\\(field - 1)"', '"ComboBox\\(field + 1)"', '"fv\\(field)"'):
        assert pattern in LAYOUT
    assert '"RaDec\\(field + (column == 0 ? 1 : 12))"' in LAYOUT


def test_grid_spacing_fields_are_degrees_then_hours() -> None:
    """RaDec1 to RaDec11 hold degree spacing and RaDec12 to RaDec22 hours;
    the layout shows each with its own marks."""
    kinds = dict(re.findall(r"object (RaDec\d+): TRaDec.*?kind = (\w+)", PAGE, re.S))
    assert all(kinds[f"RaDec{n}"] == "DE" for n in range(1, 12))
    assert all(kinds[f"RaDec{n}"] == "RA" for n in range(12, 23))
    assert "hours: column == 1" in LAYOUT


def test_chart_window_uses_the_layout_and_new_name_on_macos_only() -> None:
    block = re.search(
        r"TLiveSettings\.Attach\(ConfigChart, ConfigChart\.Panel1, ConfigChart\.Button4Click\);"
        r"\n(.*?)\{\$endif\}",
        MAIN,
        re.S,
    )
    assert block and (
        "ShowNativeSetup(ConfigChart, ConfigChart.f_config_chart1, 'chart', rsChartFeatures);"
        in block.group(1)
    )
    assert 'case "chart":' in BRIDGE
    assert "rsChartFeatures = 'Chart Features';" in UNIT
    # The menu item is renamed under Cocoa only; Linux keeps its caption.
    rename = re.search(
        r"SetupChart\.Caption := accel \+ rsChartCoordin \+ Ellipsis;\n.*?\n"
        r"  \{\$ifdef LCLCocoa\}\n(.*?)\{\$endif\}",
        MAIN,
        re.S,
    )
    assert rename and "SetupChart.Caption := accel + rsChartFeatures + Ellipsis;" in rename.group(1)


def test_title_survives_the_form_setting_its_caption() -> None:
    """Tf_configchart.SetLang sets the caption again on a language change;
    the native window sets its title each time it shows."""
    show = re.search(r"procedure TNativeSetup\.FormShow.*?\nend;", UNIT, re.S)
    assert show and "FForm.Caption := FTitle;" in show.group(0)


def test_angle_fields_and_pop_up_text_reach_the_page() -> None:
    """TRaDec has no text setter and setting its Value runs no handler; a
    projection pop-up gets its text set, leaving no selected item."""
    assert "SetFloatProp(C, 'Value', Number);" in UNIT
    assert "GetMethodProp(C, 'OnChange')" in UNIT
    assert "GetStrProp(C, 'Text')" in UNIT
    assert "Items.IndexOf(TCustomComboBox(C).Text)" in UNIT
    assert "struct SetupAngleField: View" in BRIDGE


def test_swift_source_is_built_and_checked() -> None:
    assert "skychart/macos/SetupChart.swift" in BUILD
    assert "macos/SetupChart.swift" in MAKEFILE
    assert "skychart/macos/SetupChart.swift" in SUITE


def test_first_tab_is_coordinates_on_macos_only() -> None:
    """In a window named Chart Features, "Chart, coordinates" as the first
    tab repeats the old name; it is renamed where the window is made and
    again after a language change resets it, under LCLCocoa only."""
    assert "rsCoordinates = 'Coordinates';" in UNIT
    renames = re.findall(
        r"\{\$ifdef LCLCocoa\}(?:(?!\{\$endif\}).)*?"
        r"ConfigChart\.f_config_chart1\.Page1\.Caption := rsCoordinates;",
        MAIN,
        re.S,
    )
    assert len(renames) == 2
    assert (
        "ConfigChart.SetLang;\n      {$ifdef LCLCocoa}\n      ConfigChart.f_config_chart1.Page1"
        in MAIN
    )
