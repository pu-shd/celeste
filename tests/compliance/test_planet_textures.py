# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import io
import json
from pathlib import Path

import pytest
from PIL import Image

from tools.data_pipeline.planet_textures import check_maps, render_texture

ROOT = Path(__file__).resolve().parents[2]


def test_all_planet_textures_have_pinned_inputs_and_licenses() -> None:
    original = json.loads((ROOT / "tests/data/planet-textures-before.json").read_text())
    recipe = json.loads((ROOT / "data/images/planets.json").read_text())
    assert {r["path"] for r in recipe["textures"]} == {r["path"] for r in original["files"]}
    assert len(recipe["textures"]) == 34
    assert check_maps(ROOT, recipe, check=True) == 34
    for row in recipe["textures"]:
        assert row["license"] and row["credit"] and row["source"]["url"].startswith("https://")
    before = next(r for r in original["files"] if r["path"].endswith("/jupiter.jpg"))
    assert hashlib.sha256((ROOT / before["path"]).read_bytes()).hexdigest() == before["sha256"]


def test_texture_transform_preserves_orientation_and_rejects_changed_input() -> None:
    source = Image.new("RGB", (8, 4))
    source.paste((255, 0, 0), (0, 0, 4, 2))
    source.paste((0, 255, 0), (4, 0, 8, 2))
    source.paste((0, 0, 255), (0, 2, 4, 4))
    source.paste((255, 255, 255), (4, 2, 8, 4))
    stream = io.BytesIO()
    source.save(stream, format="PNG")
    raw = stream.getvalue()
    digest = hashlib.sha256(raw).hexdigest()
    out = render_texture(raw, digest, "map", 8, 4)
    with Image.open(io.BytesIO(out)) as result:
        assert result.size == (8, 4)
        for x, y, channel in [(0, 0, 0), (7, 0, 1), (0, 3, 2)]:
            color = result.getpixel((x, y))
            assert isinstance(color, tuple) and color[channel] > 240
    with pytest.raises(ValueError, match="checksum"):
        render_texture(raw + b"changed", digest, "map", 8, 4)
    with pytest.raises(ValueError, match="transform"):
        render_texture(raw, digest, "unparsed", 8, 4)


def test_disk_and_ring_previews_keep_black_background_and_transparency() -> None:
    source = Image.new("RGBA", (8, 4), (255, 64, 0, 128))
    stream = io.BytesIO()
    source.save(stream, format="PNG")
    raw = stream.getvalue()
    digest = hashlib.sha256(raw).hexdigest()
    for transform in ["sun-disk", "ring"]:
        data = render_texture(raw, digest, transform, 32, 32)
        with Image.open(io.BytesIO(data)) as result:
            corner = result.getpixel((0, 0))
            assert isinstance(corner, tuple) and max(corner) < 10
            visible = result.getpixel((26, 16))
            assert isinstance(visible, tuple) and 110 < visible[0] < 145
            if transform == "ring":
                center = result.getpixel((16, 16))
                assert isinstance(center, tuple) and max(center) < 10
