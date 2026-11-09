# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import io
from pathlib import Path

import pytest
from PIL import Image

from tools.data_pipeline.earthmaps import render, write_maps


def source() -> bytes:
    image = Image.new("RGB", (64, 32))
    for x in range(64):
        for y in range(32):
            image.putpixel(
                (x, y),
                ((240, 10, 10), (10, 240, 10), (10, 10, 240), (240, 240, 10))[
                    (x >= 32) + 2 * (y >= 16)
                ],
            )
    output = io.BytesIO()
    image.save(output, format="JPEG", quality=100, subsampling=0)
    return output.getvalue()


def test_resampling_preserves_global_orientation_and_produces_required_sizes() -> None:
    original = source()
    result = render(
        original, hashlib.sha256(original).hexdigest(), {"small.jpg": 16, "tiny.jpg": 8}
    )
    assert set(result) == {"small.jpg", "tiny.jpg"}
    for name, width in [("small.jpg", 16), ("tiny.jpg", 8)]:
        image = Image.open(io.BytesIO(result[name]))
        assert image.size == (width, width // 2) and image.mode == "RGB"
        points = [(1, 1), (width - 2, 1), (1, width // 2 - 2), (width - 2, width // 2 - 2)]
        for point, expected in zip(
            points, [(240, 10, 10), (10, 240, 10), (10, 10, 240), (240, 240, 10)], strict=True
        ):
            pixel = image.getpixel(point)
            assert isinstance(pixel, tuple)
            assert max(abs(a - b) for a, b in zip(pixel, expected, strict=True)) < 25
    assert (
        render(original, hashlib.sha256(original).hexdigest(), {"small.jpg": 16})["small.jpg"]
        == result["small.jpg"]
    )


def test_changed_invalid_or_too_small_sources_fail() -> None:
    original = source()
    for raw, checksum, size in [
        (original, "0" * 64, 16),
        (b"not jpeg", hashlib.sha256(b"not jpeg").hexdigest(), 16),
        (original, hashlib.sha256(original).hexdigest(), 128),
    ]:
        with pytest.raises(ValueError):
            render(raw, checksum, {"out.jpg": size})


def test_unsafe_output_is_rejected_before_any_write(tmp_path: Path) -> None:
    recipe = {
        "pillow_version": "13.0.0",
        "source": {"path": "data/sources/input.jpg"},
        "outputs": [{"path": "../escape.jpg", "width": 1024, "sha256": "a" * 64}],
    }
    with pytest.raises(ValueError, match="output"):
        write_maps(tmp_path, recipe, check=False)
    assert list(tmp_path.iterdir()) == []


def test_committed_earthmaps_reproduce_offline_and_have_reviewed_manifest_entries() -> None:
    import json

    root = Path(__file__).resolve().parents[2]
    recipe = json.loads((root / "data/images/earth.json").read_text())
    assert write_maps(root, recipe, check=True) == 2
    manifest = json.loads((root / "data/PROVENANCE.json").read_text())
    pending = json.loads((root / "data/known-pending.json").read_text())
    selected = [r for r in manifest["files"] if r["path"].startswith("data/earthmap/")]
    assert len(selected) == 2
    for row in selected:
        assert row["review"] == "approved" and row["license"] == "LicenseRef-NASA-Public-Domain"
        assert row["path"] not in pending
