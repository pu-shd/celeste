# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from io import BytesIO
from pathlib import Path

from PIL import Image

from tools.data_pipeline.star_atlases import CELL, DEFAULT, FORM, form_with_atlas, outputs

ROOT = Path(__file__).resolve().parents[2]


def test_star_atlases_have_documented_source_and_rights() -> None:
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    rows = [
        row
        for row in manifest["files"]
        if row["path"].startswith("data/stars/")
        or row["path"] == "data/Themes/default/starshape.bmp"
    ]
    assert len(rows) == 9
    for row in rows:
        assert row["review"] == "approved", row["path"]
        assert row["license"] == "GPL-3.0-or-later"
        assert row["pipeline"] == "tools/data_pipeline/star_atlases.py"


def test_star_atlases_and_form_are_reproducible() -> None:
    generated = outputs()
    assert len(set(generated.values())) == 8
    for path, data in generated.items():
        assert (ROOT / path).read_bytes() == data
        with Image.open(BytesIO(data)) as image:
            assert image.mode == "RGB" and image.size == (209, 133)
            for row in range(7):
                previous_energy = CELL**2 * 255 * 3
                for column in range(11):
                    left = column * CELL
                    top = row * CELL
                    tile = image.crop((left, top, left + CELL, top + CELL))
                    assert tile.getpixel((0, 0)) == (0, 0, 0)
                    assert tile.getpixel((CELL // 2, CELL // 2)) != (0, 0, 0)
                    energy = sum(tile.tobytes())
                    assert 0 < energy < previous_energy
                    previous_energy = energy
    form = (ROOT / FORM).read_bytes()
    assert form_with_atlas(form, generated[DEFAULT]) == form
