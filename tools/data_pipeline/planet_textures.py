# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
# Modified by catoastro contributors, 2026.
"""Offline planetary texture transformations with pinned inputs and output hashes."""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import math
import re
from pathlib import Path
from typing import Any

from PIL import Image, __version__

NAMES = frozenset(
    (
        "ariel callisto charon deimos dione earth enceladus europa ganymede hyperion iapetus io "
        "jupiter mars mercury mimas miranda moon neptune oberon phobos pluto rhea saturn "
        "saturn_ring sun-0 sun tethys titan titania triton umbriel uranus venus"
    ).split()
)
SHA = re.compile(r"[0-9a-f]{64}")


def render_texture(raw: bytes, digest: str, transform: str, width: int, height: int) -> bytes:
    if (
        len(raw) > 32 * 1024 * 1024
        or not SHA.fullmatch(digest)
        or hashlib.sha256(raw).hexdigest() != digest
    ):
        raise ValueError("source checksum/size differs")
    if transform not in {"identity", "map", "sun-disk", "ring"}:
        raise ValueError("unknown texture transform")
    if (
        type(width) is not int
        or type(height) is not int
        or not 1 <= width <= 4096
        or not 1 <= height <= 2048
    ):
        raise ValueError("invalid texture dimensions")
    with Image.open(io.BytesIO(raw)) as source:
        if source.format not in {"JPEG", "PNG"} or source.width * source.height > 64_000_000:
            raise ValueError("invalid source image")
        source.load()
        if transform != "ring" and source.width != 2 * source.height:
            raise ValueError("global map must be 2:1")
        if transform == "identity":
            if source.size != (width, height):
                raise ValueError("identity dimensions differ")
            return raw
        if transform == "map":
            if width != 2 * height:
                raise ValueError("output map must be 2:1")
            result = source.convert("RGB").resize((width, height), Image.Resampling.LANCZOS)
        else:
            if width != height:
                raise ValueError("disk and ring must be square")
            result = Image.new("RGB", (width, height), (0, 0, 0))
            rgba = source.convert("RGBA")
            center = (width - 1) / 2
            radius = 405 if transform == "sun-disk" and width == 1024 else center - 1
            for y in range(height):
                for x in range(width):
                    xx, yy = (x - center) / radius, (y - center) / radius
                    rr = xx * xx + yy * yy
                    if rr > 1:
                        continue
                    if transform == "sun-disk":
                        longitude = math.atan2(xx, math.sqrt(max(0.0, 1 - rr)))
                        latitude = math.asin(-yy)
                        sx = min(
                            source.width - 1, int((longitude / (2 * math.pi) + 0.5) * source.width)
                        )
                        sy = min(source.height - 1, int((0.5 - latitude / math.pi) * source.height))
                    else:
                        radial = math.sqrt(rr)
                        if radial < 0.48:
                            continue
                        sx = min(source.width - 1, int((radial - 0.48) / 0.52 * source.width))
                        sy = source.height // 2
                    color = rgba.getpixel((sx, sy))
                    if not isinstance(color, tuple) or len(color) != 4:
                        raise ValueError("RGBA conversion failed")
                    result.putpixel(
                        (x, y), tuple(channel * color[3] // 255 for channel in color[:3])
                    )
        stream = io.BytesIO()
        result.save(
            stream,
            format="JPEG",
            quality=95,
            subsampling=0,
            optimize=False,
            progressive=False,
            exif=b"",
        )
        return stream.getvalue()


def check_maps(root: Path, recipe: dict[str, Any], *, check: bool) -> int:
    if recipe.get("schema_version") != 1 or recipe.get("pillow_version") != __version__:
        raise ValueError("unrecognized recipe or Pillow version")
    rows = recipe["textures"]
    expected = {f"tools/data/planet/{name}.jpg" for name in NAMES}
    if not isinstance(rows, list) or len(rows) != 34 or {row["path"] for row in rows} != expected:
        raise ValueError("complete exact texture inventory is required")
    generated = {}
    for row in rows:
        source = row["source"]
        name = source["path"]
        path = root / name
        target = root / row["path"]
        if (
            not isinstance(name, str)
            or not name.startswith("data/sources/")
            or ".." in Path(name).parts
            or "\\" in name
            or path.is_symlink()
            or not path.resolve().is_relative_to(root.resolve())
            or target.is_symlink()
            or not target.resolve().is_relative_to(root.resolve())
        ):
            raise ValueError("unsafe source or output path")
        if not row["license"] or not row["credit"] or not source["url"].startswith("https://"):
            raise ValueError("missing license/credit/source evidence")
        if path.stat().st_size != source["size"] or path.stat().st_size > 32 * 1024 * 1024:
            raise ValueError("source size differs")
        data = render_texture(
            path.read_bytes(), source["sha256"], row["transform"], row["width"], row["height"]
        )
        if hashlib.sha256(data).hexdigest() != row["sha256"]:
            raise ValueError("generated texture differs from recorded output hash")
        generated[target] = data
    for target, data in generated.items():
        if check:
            if target.read_bytes() != data:
                raise ValueError("committed texture differs from offline pipeline")
        else:
            temporary = target.with_suffix(".jpg.partial")
            if temporary.is_symlink():
                raise ValueError("unsafe temporary output")
            temporary.write_bytes(data)
            temporary.chmod(0o644)
            temporary.replace(target)
    return len(rows)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    try:
        count = check_maps(
            args.root,
            json.loads((args.root / "data/images/planets.json").read_text()),
            check=not args.write,
        )
    except (OSError, ValueError, KeyError, TypeError) as error:
        print("FAILED: planetary texture pipeline: " + str(error))
        return 1
    print(f"PASS: {count} planetary textures match pinned inputs and output hashes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
