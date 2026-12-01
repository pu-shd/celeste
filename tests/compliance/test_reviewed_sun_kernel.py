# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

from tools.data_pipeline.sun_kernel import CREDITS, OUTPUT, RECIPE, read_sun

ROOT = Path(__file__).resolve().parents[2]
NAME = "data/spice_eph/navceleste-sun-de440s.bsp"


def test_user_spk_support_uses_the_reviewed_sun_extract() -> None:
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    kernels = {row["path"]: row for row in manifest["files"] if row["path"].endswith(".bsp")}
    assert NAME in kernels
    assert kernels[NAME]["review"] == "approved"
    assert "data/spice_eph/cdcsun.bsp" not in kernels
    assert Path(NAME).name in (ROOT / "skychart/cu_calceph.pas").read_text()


def test_sun_kernel_contains_the_exact_reviewed_segment_and_modifier() -> None:
    recipe = json.loads((ROOT / RECIPE).read_text())
    kernel = (ROOT / OUTPUT).read_bytes()
    start, end, coefficients = read_sun(kernel)
    assert (start, end) == (recipe["start_et"], recipe["end_et"])
    assert len(coefficients) == 1918032
    assert CREDITS[0].encode() in kernel[:2048]
