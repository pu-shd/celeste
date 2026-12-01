# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

from tools.data_pipeline.constellation_geometry import FIGURES, OUTPUT, build

ROOT = Path(__file__).resolve().parents[2]


def test_constellation_geometry_uses_the_reviewed_inputs() -> None:
    rows = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    reviewed = {row["path"]: row for row in rows}
    for name, license_id in {
        "DefaultConstL.cln": "CC-BY-4.0",
        "IAU_ConstL.cln": "CC-BY-4.0",
        "constb.cby": "BSD-3-Clause",
    }.items():
        row = reviewed["data/constellation/" + name]
        assert row["review"] == "approved", name
        assert row["license"] == license_id


def test_native_figure_and_border_formats_rebuild_from_the_pins() -> None:
    tables = build(ROOT)
    for name, text in tables.items():
        assert text == (ROOT / OUTPUT / name).read_text(), name
    first, second = FIGURES
    assert tables[first] == tables[second]
    figures = [row.split() for row in tables[first].splitlines()[1:]]
    assert len(figures) == 716 and len({row[0] for row in figures}) == 88
    assert len({star for _, first, second in figures for star in (first, second)}) == 672
    boundary = [row.split() for row in tables["constb.cby"].splitlines()]
    assert len(boundary) == 1066 and len({row[-1] for row in boundary}) == 269
