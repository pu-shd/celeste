# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Build the chart's original planetary glyphs and Xplanet display profiles."""

from __future__ import annotations

import math
import struct
import zlib
from collections.abc import Callable
from itertools import pairwise
from pathlib import Path

SIZE = 20
SAMPLES = (0.125, 0.375, 0.625, 0.875)
OUTPUT = Path("tools/data/planet")
Point = tuple[float, float]
Shape = Callable[[float, float], bool]


def stroke(start: Point, end: Point) -> Shape:
    dx, dy = end[0] - start[0], end[1] - start[1]
    length_squared = dx * dx + dy * dy

    def covers(x: float, y: float) -> bool:
        offset_x, offset_y = x - start[0], y - start[1]
        fraction = min(1.0, max(0.0, (offset_x * dx + offset_y * dy) / length_squared))
        return (offset_x - fraction * dx) ** 2 + (offset_y - fraction * dy) ** 2 <= 0.7**2

    return covers


def path(*points: Point) -> tuple[Shape, ...]:
    return tuple(stroke(start, end) for start, end in pairwise(points))


def ring(cx: float, cy: float, radius: float) -> Shape:
    return lambda x, y: abs(math.hypot(x - cx, y - cy) - radius) <= 0.7


def dot(cx: float, cy: float, radius: float) -> Shape:
    return lambda x, y: (x - cx) ** 2 + (y - cy) ** 2 <= radius**2


def crescent() -> Shape:
    outer, cutout = dot(9, 10, 7), dot(13, 7, 6.5)
    return lambda x, y: outer(x, y) and not cutout(x, y)


GLYPHS = {
    1: (
        ring(10, 9, 3.6),
        *path((5, 2), (7, 5), (13, 5), (15, 2)),
        *path((10, 13), (10, 18)),
        *path((7, 15), (13, 15)),
    ),
    2: (ring(10, 7, 4.2), *path((10, 11), (10, 18)), *path((7, 15), (13, 15))),
    4: (ring(8, 12, 4.3), *path((11, 9), (17, 3), (17, 8)), *path((12, 3), (17, 3))),
    5: (*path((5, 6), (8, 4), (10, 5), (9, 9), (4, 13), (16, 13)), *path((13, 5), (13, 18))),
    6: (
        *path((7, 3), (7, 13), (10, 10), (13, 10), (14, 12), (13, 16), (15, 18)),
        *path((4, 6), (11, 6)),
    ),
    7: (ring(10, 15, 2.5), *path((10, 13), (10, 5)), *path((5, 4), (5, 10), (15, 10), (15, 4))),
    8: (
        *path((5, 6), (5, 10), (7, 12), (13, 12), (15, 10), (15, 6)),
        *path((10, 4), (10, 18)),
        *path((7, 15), (13, 15)),
        *path((4, 8), (5, 6), (6, 8)),
        *path((9, 6), (10, 4), (11, 6)),
        *path((14, 8), (15, 6), (16, 8)),
    ),
    9: (
        *path((6, 17), (6, 4), (11, 4), (14, 6), (14, 8), (11, 10), (6, 10)),
        *path((6, 17), (14, 17)),
    ),
    10: (ring(10, 10, 6.1), dot(10, 10, 1.5)),
    11: (crescent(),),
}


def png(shapes: tuple[Shape, ...]) -> bytes:
    def chunk(kind: bytes, payload: bytes) -> bytes:
        return (
            struct.pack(">I", len(payload))
            + kind
            + payload
            + struct.pack(">I", zlib.crc32(kind + payload))
        )

    pixels = bytearray()
    for y in range(SIZE):
        pixels.append(0)  # PNG filter type None.
        for x in range(SIZE):
            coverage = sum(
                any(shape(x + dx, y + dy) for shape in shapes) for dx in SAMPLES for dy in SAMPLES
            )
            pixels.extend([coverage * 255 // len(SAMPLES) ** 2] * 3)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes(pixels), level=0))
        + chunk(b"IEND", b"")
    )


CONFIG_HEADER = """# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
# Modified by catoastro contributors, 2026.

[default]
draw_orbit=false
grid=false
shade=25
twilight=5
"""
PROFILES = {
    "xplanet.config": """
# Chart-sized surface images have no body labels.
min_radius_for_label=10000

[sun]
magnify=0.0001
""",
    "xplanet2.config": """
# Planet details include bodies in the line of sight.
min_radius_for_label=0.01
""",
    "xplanet3.config": """
# Keep planet detail visible during a line of sight through the Earth.
min_radius_for_label=0.01

[earth]
magnify=0.000001
""",
}


def outputs() -> dict[str, bytes]:
    files = {f"symbol{body}.png": png(shapes) for body, shapes in GLYPHS.items()}
    files.update(
        {name: (CONFIG_HEADER + profile).encode("ascii") for name, profile in PROFILES.items()}
    )
    return files


if __name__ == "__main__":
    for name, payload in outputs().items():
        (OUTPUT / name).write_bytes(payload)
