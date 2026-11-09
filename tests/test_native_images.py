from __future__ import annotations

import struct
from pathlib import Path

import pytest

from cartes.native_images import PREVIEW_NAMES, bmp_summary, guest_script


def bmp(*, varied: bool = True) -> bytes:
    pixels = b"".join(
        bytes((x, y, (x + y) % 256)) if varied else b"\0\0\0"
        for y in range(128)
        for x in range(128)
    )
    header = b"BM" + struct.pack("<IHHI", 54 + len(pixels), 0, 0, 54)
    dib = struct.pack("<IiiHHIIiiII", 40, 128, 128, 1, 24, 0, len(pixels), 0, 0, 0, 0)
    return header + dib + pixels


def test_native_render_requires_dimensions_complete_pixels_and_varied_colour() -> None:
    report = bmp_summary(bmp())
    assert report["width"] == report["height"] == 128
    assert report["colours"] > 16
    assert "bmp_summary" in guest_script()
    for data in [b"", bmp()[:-5], bmp(varied=False), b"bad header" + bmp()]:
        with pytest.raises(ValueError):
            bmp_summary(data)


@pytest.mark.parametrize("change", ["none", "missing", "corrupt", "duplicate", "count"])
def test_exported_render_evidence_requires_complete_matching_previews(
    tmp_path: Path, change: str
) -> None:
    import hashlib
    import json

    from cartes.native_images import validate_evidence

    rows = []
    for name in sorted(PREVIEW_NAMES):
        raw = b"\x89PNG\r\n\x1a\nfixture" if name.endswith("png") else b"\xff\xd8fixture"
        (tmp_path / name).write_bytes(raw)
        (tmp_path / name.replace(".", "-")).with_suffix(".bmp").write_bytes(bmp())
        rows.append(
            {
                "image": name,
                "width": 128,
                "height": 128,
                "colours": 16384,
                "sha256": hashlib.sha256(raw).hexdigest(),
            }
        )
    if change == "corrupt":
        (tmp_path / "earth.png").write_bytes(b"changed")
    if change == "duplicate":
        rows[1] = rows[0]
    if change == "count":
        rows.pop()
    report = tmp_path / "report.json"
    if change != "missing":
        report.write_text(json.dumps({"result": "pass", "renders": rows}))
    if change == "none":
        assert validate_evidence(tmp_path) == report
    else:
        with pytest.raises((ValueError, OSError)):
            validate_evidence(tmp_path)


def test_planet_texture_inventory_cannot_be_replaced_by_only_three_legacy_probes(
    tmp_path: Path,
) -> None:
    import json

    from cartes.native_images import validate_evidence
    from tests.native_fixtures import preview, render

    names = ["earth.png", "earth.jpg", "moon.png"]
    for name in names:
        (tmp_path / name).write_bytes(preview(name))
        (tmp_path / (name.replace(".", "-") + ".bmp")).write_bytes(bmp())
    (tmp_path / "report.json").write_text(
        json.dumps({"result": "pass", "renders": [render(n) for n in names]})
    )
    with pytest.raises(ValueError, match="incomplete"):
        validate_evidence(tmp_path)
