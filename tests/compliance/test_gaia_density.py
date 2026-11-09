# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
import math
import struct
from itertools import pairwise
from pathlib import Path

import pytest

from tools.data_pipeline.gaia_density import (
    boundary_loops,
    catalog_header,
    cell_center,
    read_density,
)

ROOT = Path(__file__).resolve().parents[2]


def test_healpix_nested_centers_match_the_twelve_base_faces() -> None:
    for face in range(12):
        ra, dec = cell_center(1, face)
        expected_dec = math.degrees(math.asin(2 / 3)) * (1 if face < 4 else -1 if face > 7 else 0)
        expected_ra = (face % 4) * 90 + (45 if face < 4 or face > 7 else 0)
        assert ra == pytest.approx(expected_ra, abs=1e-12)
        assert dec == pytest.approx(expected_dec, abs=1e-12)
    assert cell_center(2, 0) == pytest.approx((45, math.degrees(math.asin(1 / 3))))
    assert cell_center(2, 1) == pytest.approx((67.5, math.degrees(math.asin(2 / 3))))
    assert cell_center(2, 2) == pytest.approx((22.5, math.degrees(math.asin(2 / 3))))
    for args in [(0, 0), (3, 0), (2, -1), (2, 48)]:
        with pytest.raises(ValueError):
            cell_center(*args)


def test_density_table_rejects_missing_duplicate_out_of_range_and_wrong_totals() -> None:
    raw = b"healpix6,stars\n" + b"".join(f"{i},2\n".encode() for i in range(12))
    assert read_density(raw, nside=1, expected_total=24) == [2] * 12
    for bad in [
        raw.replace(b"11,2", b"10,2"),
        raw.replace(b"11,2", b"12,2"),
        raw.replace(b"11,2", b"11,-1"),
        raw.replace(b"11,2\n", b""),
        raw.replace(b"stars", b"magnitude"),
    ]:
        with pytest.raises(ValueError):
            read_density(bad, nside=1, expected_total=24)
    with pytest.raises(ValueError):
        read_density(raw, nside=1, expected_total=25)


def test_shared_pixel_edges_form_closed_boundaries_without_internal_grid_lines() -> None:
    # Adjacent squares share an edge, while a second island stays separate.
    squares = [
        [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)],
        [(1.0, 0.0), (2.0, 0.0), (2.0, 1.0), (1.0, 1.0)],
        [(4.0, 0.0), (5.0, 0.0), (5.0, 1.0), (4.0, 1.0)],
    ]
    loops = boundary_loops(squares)
    assert len(loops) == 2
    assert sorted(len(loop) for loop in loops) == [5, 7]
    assert all(loop[0] == loop[-1] for loop in loops)
    assert sum(len(loop) - 1 for loop in loops) == 10
    assert boundary_loops(squares) == loops


def test_new_catalog_header_uses_the_existing_cdcline1_binary_contract() -> None:
    header = catalog_header("mwf", filled=True)
    assert len(header) == 1251
    assert struct.unpack_from("<I", header)[0] == 1251
    assert header[4:12] == b"CDCLINE1"
    assert struct.unpack_from("<ii", header, 66) == (9, 1)
    assert struct.unpack_from("<4i", header, 206) == (1, 5, 0, 9)
    assert struct.unpack_from("<4i", header, 426) == (4, 4, 0, 1)
    assert struct.unpack_from("<3d", header, 74) == (2000.0, 2000.0, 12.0)


def test_recorded_gaia_input_regenerates_every_shipped_dot_and_contour_byte() -> None:
    from tools.data_pipeline.gaia_density import generate

    raw = (ROOT / "data/sources/gaia-dr3-density-order6.csv").read_bytes()
    generated = generate(raw)
    recipe = json.loads((ROOT / "data/gaia-milkyway.json").read_text())
    assert set(generated) == {row["path"] for row in recipe["outputs"]}
    for row in recipe["outputs"]:
        data = generated[row["path"]]
        assert (ROOT / row["path"]).read_bytes() == data
        assert len(data) == row["size"]
        assert hashlib.sha256(data).hexdigest() == row["sha256"]
    assert recipe["dot_points"] > 10000 and recipe["catalog_loops"] > 10
    assert "all: gaia-density-check" in (ROOT / "skychart/Makefile.in").read_text()
    assert "./scripts/gaia-density-vectors.sh" in (ROOT / "scripts/compile.sh").read_text()
    assert (
        "build/gaia-density/native-report.txt"
        in (ROOT / ".github/workflows/checks.yml").read_text()
    )
    for datafile in ("mwf.dat", "mwl.dat"):
        data = generated["tools/cat/milkyway/" + datafile]
        assert len(data) == recipe["catalog_records"] * 9
        operations = data[8::9]
        assert operations.count(0) == operations.count(1) == recipe["catalog_loops"]
    with pytest.raises(ValueError):
        generate(raw + b"0,1\n")


def test_contour_holes_and_diagonally_touching_islands_remain_separate() -> None:
    def square(x: float, y: float) -> list[tuple[float, float]]:
        return [(x, y), (x + 1, y), (x + 1, y + 1), (x, y + 1)]

    ring = [square(float(x), float(y)) for x in range(3) for y in range(3) if (x, y) != (1, 1)]
    loops = boundary_loops(ring)
    assert sorted(len(loop) for loop in loops) == [5, 13]
    areas = [sum(a[0] * b[1] - b[0] * a[1] for a, b in pairwise(loop)) / 2 for loop in loops]
    assert sorted(areas) == [-1.0, 9.0]
    islands = boundary_loops([square(0.0, 0.0), square(1.0, 1.0)])
    assert sorted(len(loop) for loop in islands) == [5, 5]
