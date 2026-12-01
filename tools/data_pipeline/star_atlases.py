# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Generate original bitmap atlases for the chart's seven spectral colour bins."""

from __future__ import annotations

import argparse
import math
import re
import struct
import textwrap
from pathlib import Path

CELL = 19
RADII = (124, 111, 98, 86, 74, 62, 51, 42, 33, 24, 15)  # sixteenths of a pixel
COLOURS = (
    (158, 193, 255),
    (191, 218, 255),
    (235, 243, 255),
    (255, 249, 226),
    (255, 222, 168),
    (255, 183, 123),
    (255, 137, 106),
)
PALETTES = {
    "BW": ((255, 255, 255),) * len(COLOURS),
    "Color": COLOURS,
    "HighColor": tuple(tuple(max(0, 2 * value - 255) for value in rgb) for rgb in COLOURS),
    "Pastel": tuple(tuple((value + 255) // 2 for value in rgb) for rgb in COLOURS),
}
DEFAULT = "tools/data/Themes/default/starshape.bmp"
FORM = "skychart/pu_main.lfm"
FORM_PICTURE = re.compile(
    rb"(?m)(^    object starshape: TImage\n(?:^      [^\n]*\n)*?^      Picture.Data = \{\n)"
    rb"((?:^        [0-9A-F]+\n)+)(^      })"
)


def atlas(palette: tuple[tuple[int, ...], ...], *, photographic: bool) -> bytes:
    width = CELL * len(RADII)
    height = CELL * len(palette)
    padding = bytes((-3 * width) % 4)
    pixels = bytearray()
    for y in reversed(range(height)):
        row, cell_y = divmod(y, CELL)
        dy = cell_y - CELL // 2
        for x in range(width):
            column, cell_x = divmod(x, CELL)
            dx = cell_x - CELL // 2
            squared = (dx * dx + dy * dy) * 256
            radius = RADII[column]
            if photographic:
                support = (radius + 20) ** 2
                strength = 255 * max(0, support - squared) ** 3 // support**3
            else:
                distance = math.isqrt(squared)
                strength = 255 * min(16, max(0, radius + 8 - distance)) // 16
            pixels.extend(value * strength // 255 for value in reversed(palette[row]))
        pixels.extend(padding)
    # BITMAPFILEHEADER and BITMAPINFOHEADER, uncompressed 24-bit BGR scanlines.
    return (
        struct.pack("<2sIII", b"BM", 54 + len(pixels), 0, 54)
        + struct.pack("<IiiHHIIiiII", 40, width, height, 1, 24, 0, len(pixels), 0, 0, 0, 0)
        + pixels
    )


def outputs() -> dict[str, bytes]:
    files = {
        f"tools/data/stars/{mode}{name}.bmp": atlas(palette, photographic=mode == "Photo")
        for mode in ("Stars", "Photo")
        for name, palette in PALETTES.items()
    }
    files[DEFAULT] = files["tools/data/stars/StarsColor.bmp"]
    return files


def form_with_atlas(form: bytes, bmp: bytes) -> bytes:
    payload = b"\x07TBitmap" + struct.pack("<I", len(bmp)) + bmp
    lines = textwrap.wrap(payload.hex().upper(), 64)
    hex_data = "".join(f"        {line}\n" for line in lines).encode("ascii")
    result, matches = FORM_PICTURE.subn(lambda match: match[1] + hex_data + match[3], form)
    if matches != 1:
        raise ValueError("could not identify exactly one embedded chart star atlas")
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    args = parser.parse_args()
    files = outputs()
    form = args.root / FORM
    replacement = form_with_atlas(form.read_bytes(), files[DEFAULT])
    for name, bmp in files.items():
        (args.root / name).write_bytes(bmp)
    form.write_bytes(replacement)


if __name__ == "__main__":
    main()
