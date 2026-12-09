# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""The traced custom SF Symbols must split, trace and template icons faithfully."""

from __future__ import annotations

import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path

import numpy as np
import pytest

from tools.icons.trace_symbols import (
    ASSETS,
    BOX,
    CAP_MIDDLE,
    CATALOG_CONTENTS,
    JSON_LICENSE,
    SWIFT_PATH,
    Licence,
    accent_colour,
    contents,
    custom_rows,
    layer_paths,
    layers,
    normalize_svg,
    opening,
    source_licence,
    swift_symbols,
    symbol_name,
    template,
    trace,
)


def test_opening_adds_nothing_at_the_image_edge() -> None:
    mask = np.zeros((32, 32), dtype=bool)
    assert not opening(mask, radius=3).any()


def test_opening_keeps_wide_shapes_and_drops_thin_ones() -> None:
    mask = np.zeros((40, 40), dtype=bool)
    mask[5:25, 5:25] = True  # 20 px square survives
    mask[30, :] = True  # 1 px line is removed
    opened = opening(mask, radius=3)
    assert opened[5:25, 5:25].all()
    assert not opened[30].any()
    assert opened.sum() == 400


def test_solid_artwork_has_no_secondary_layer() -> None:
    rgba = np.zeros((64, 64, 4), dtype=np.uint8)
    rgba[16:48, 16:48] = (51, 51, 51, 255)
    assert [layer.colour for layer in layers(rgba)] == ["primary"]


def test_light_or_translucent_fills_become_secondary() -> None:
    rgba = np.zeros((64, 64, 4), dtype=np.uint8)
    rgba[4:20, 4:60] = (51, 51, 51, 255)  # solid artwork
    rgba[30:60, 4:60] = (77, 77, 77, 128)  # half-transparent fill, as in update-grs
    found = {layer.colour: layer.mask for layer in layers(rgba)}
    assert sorted(found) == ["primary", "secondary"]
    assert found["primary"][10, 30] and not found["primary"][45, 30]
    assert found["secondary"][45, 30] and not found["secondary"][10, 30]


def test_accents_are_grouped_by_system_colour() -> None:
    rgba = np.zeros((64, 64, 4), dtype=np.uint8)
    rgba[4:20, 4:60] = (51, 51, 51, 255)
    rgba[30:40, 4:60] = (255, 0, 0, 255)
    rgba[45:60, 4:60] = (0, 200, 60, 255)
    rgba[62, 62] = (0, 0, 255, 255)  # a single pixel is noise
    assert [layer.colour for layer in layers(rgba)] == [
        "primary",
        "systemGreenColor",
        "systemRedColor",
    ]
    assert accent_colour(5) == accent_colour(350) == "systemRedColor"
    assert accent_colour(210) == "systemBlueColor"


def test_white_knockouts_stay_open() -> None:
    rgba = np.zeros((64, 64, 4), dtype=np.uint8)
    rgba[8:56, 8:56] = (51, 51, 51, 255)
    rgba[24:40, 24:40] = (255, 255, 255, 255)
    (primary,) = layers(rgba)
    assert primary.mask[16, 16] and not primary.mask[32, 32]


def test_trace_scales_a_square_into_the_symbol_box() -> None:
    mask = np.zeros((176, 176), dtype=bool)
    mask[44:132, 44:132] = True
    data = trace(mask)
    assert data.startswith("M") and data.rstrip().endswith("Z")
    numbers = [float(n) for n in re.findall(r"-?\d+\.\d+", data)]
    xs, ys = numbers[0::2], numbers[1::2]
    assert min(xs) == pytest.approx(BOX / 4, abs=0.5)
    assert max(xs) == pytest.approx(3 * BOX / 4, abs=0.5)
    # Centred on the middle of the cap height.
    assert (min(ys) + max(ys)) / 2 == pytest.approx(CAP_MIDDLE, abs=0.5)


def test_trace_keeps_holes() -> None:
    mask = np.zeros((176, 176), dtype=bool)
    mask[20:156, 20:156] = True
    mask[60:116, 60:116] = False
    assert trace(mask).count("M") == 2


def test_normalize_svg_moves_tspan_styles_onto_text() -> None:
    source = (
        '<svg xmlns="http://www.w3.org/2000/svg"><text style="font-size:40px;'
        'font-family:sans-serif"><tspan style="font-size:8px;font-weight:bold;'
        '-inkscape-font-specification:Sans Bold">Eq</tspan></text></svg>'
    )
    root = ET.fromstring(normalize_svg(source))
    text = root.find("{http://www.w3.org/2000/svg}text")
    assert text is not None
    style = text.get("style", "")
    assert "font-size:8px" in style
    assert "font-weight:700" in style
    assert "font-family:Arial" in style
    assert "inkscape" not in style
    span = text.find("{http://www.w3.org/2000/svg}tspan")
    assert span is not None and span.get("style") == style


def test_source_licence_reads_dep5_continuation_lines(tmp_path: Path) -> None:
    dep5 = tmp_path / "dep5"
    dep5.write_text(
        "Format: x\n\n"
        "Files: other.svg\n"
        "Copyright: Someone\n"
        "License: MIT\n\n"
        "Files: a.svg\n"
        " tools/data/Themes/src/svg/daylight/22x22/telescope-move.svg\n"
        "Copyright: 2015 Mattia Verga\n"
        "License: MIT\n"
    )
    assert source_licence("telescope-move", dep5) == Licence("2015 Mattia Verga", "MIT")
    with pytest.raises(LookupError):
        source_licence("missing", dep5)


def test_symbol_names_follow_the_theme_names() -> None:
    assert symbol_name("telescope-move") == "celeste.telescope.move"
    assert symbol_name("FOV-bar") == "celeste.fov.bar"


def test_template_layers_and_notices() -> None:
    text = template(
        "celeste.x",
        "x",
        [("primary", "M0 0Z"), ("secondary", "M1 1Z"), ("systemRedColor", "M2 2Z")],
        Licence("2015 A; Copyright 2016 B", "MIT"),
    )
    root = ET.fromstring(text)
    group = root.find(".//*[@id='Regular-M']")
    assert group is not None
    assert [path.get("class") for path in group] == [
        "monochrome-0 multicolor-0:tintColor hierarchical-0:primary",
        "monochrome-1 multicolor-1:tintColor hierarchical-1:secondary",
        "monochrome-2 multicolor-2:systemRedColor hierarchical-2:secondary",
    ]
    assert "SPDX-License-Identifier: MIT" in text
    assert "SPDX-FileCopyrightText: 2015 A" in text
    assert "SPDX-FileCopyrightText: 2016 B" in text
    assert "SPDX-FileCopyrightText: 2026 Celeste contributors" in text


def test_committed_catalog_covers_every_custom_icon() -> None:
    rows = custom_rows()
    assert len(rows) == 30
    expected = {symbol_name(row.theme) + ".symbolset" for row in rows}
    assert {p.name for p in ASSETS.iterdir() if p.is_dir()} == expected
    assert json.loads((ASSETS / "Contents.json").read_text()) == json.loads(CATALOG_CONTENTS)
    for row in rows:
        name = symbol_name(row.theme)
        folder = ASSETS / f"{name}.symbolset"
        assert (folder / "Contents.json").read_text() == contents(name)
        assert (folder / "Contents.json.license").read_text() == JSON_LICENSE
        text = (folder / f"{name}.svg").read_text()
        licence = source_licence(row.theme)
        assert f"SPDX-License-Identifier: {licence.identifier}" in text
        assert f"22x22/{row.theme}.svg" in text
        group = ET.fromstring(text).find(".//*[@id='Regular-M']")
        assert group is not None and len(group) >= 1
        assert group[0].get("class", "").endswith("hierarchical-0:primary")


def test_layer_paths_read_template_colours_in_order() -> None:
    text = template(
        "celeste.x",
        "x",
        [("primary", "M0 0Z"), ("secondary", "M1 1Z"), ("systemBlueColor", "M2 2Z")],
        Licence("2015 A", "MIT"),
    )
    assert layer_paths(text) == [
        ("primary", "M0 0Z"),
        ("secondary", "M1 1Z"),
        ("systemBlueColor", "M2 2Z"),
    ]


def test_swift_symbols_are_generated_from_the_catalog() -> None:
    rows = custom_rows()
    source = swift_symbols(rows)
    assert SWIFT_PATH.read_text() == source, (
        "run: .venv/bin/python -m tools.icons.trace_symbols --write"
    )
    indexes = set(map(int, re.findall(r"^        (\d+): \[$", source, re.M)))
    assert indexes == {row.index for row in rows}
    header = source.split("\n", 1)[0]
    assert header == "// SPDX-License-Identifier: GPL-3.0-or-later AND LGPL-3.0-or-later AND MIT"
    for row in rows:
        assert f"// {row.theme}.svg, {source_licence(row.theme).identifier}" in source
    colours = set(re.findall(r'^            \("(\w+)", "M', source, re.M))
    assert colours <= {
        "primary",
        "secondary",
        "systemRedColor",
        "systemOrangeColor",
        "systemYellowColor",
        "systemGreenColor",
        "systemBlueColor",
        "systemPurpleColor",
    }
    # Only the commands Symbols.swift parses.
    for data in re.findall(r'"(M[^"]*)"', source):
        assert set(re.sub(r"[-0-9. ]", "", data)) <= set("MLCZ")
