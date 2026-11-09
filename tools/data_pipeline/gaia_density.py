# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Offline Gaia DR3 count-map conversion; no photographic Milky Way inputs."""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import math
import struct
from pathlib import Path

Point = tuple[float, float]


def _nside(nside: int) -> None:
    if type(nside) is not int or not 1 <= nside <= 1024 or nside & (nside - 1):
        raise ValueError("HEALPix nside must be a bounded power of two")


def _face(nside: int, pixel: int) -> tuple[int, int, int]:
    _nside(nside)
    if type(pixel) is not int or not 0 <= pixel < 12 * nside * nside:
        raise ValueError("HEALPix pixel outside the full-sky nested range")
    face, number = divmod(pixel, nside * nside)
    x = y = 0
    for bit in range(nside.bit_length() - 1):
        x |= ((number >> (2 * bit)) & 1) << bit
        y |= ((number >> (2 * bit + 1)) & 1) << bit
    return face, x, y


def _angle(nside: int, face: int, x: float, y: float) -> Point:
    # HEALPix equal-area face geometry (Gorski et al. 2005), in degrees.
    row = (2 if face < 4 else 3 if face < 8 else 4) * nside - x - y - 1
    column = (1, 3, 5, 7, 0, 2, 4, 6, 1, 3, 5, 7)[face]
    width = float(nside)
    if row < nside:
        width = row
        z = 1 - width * width / (3 * nside * nside)
    elif row > 3 * nside:
        width = 4 * nside - row
        z = -1 + width * width / (3 * nside * nside)
    else:
        z = (2 * nside - row) * 2 / (3 * nside)
    if width == 0:
        return 0.0, 90.0 if z > 0 else -90.0
    longitude = (column * width + x - y) * 45 / width
    return longitude % 360, math.degrees(math.asin(max(-1.0, min(1.0, z))))


def cell_center(nside: int, pixel: int) -> Point:
    face, x, y = _face(nside, pixel)
    return _angle(nside, face, float(x), float(y))


def cell_corners(nside: int, pixel: int) -> list[Point]:
    face, x, y = _face(nside, pixel)
    return [
        _angle(nside, face, x + dx, y + dy)
        for dx, dy in [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)]
    ]


def read_density(raw: bytes, *, nside: int, expected_total: int) -> list[int]:
    _nside(nside)
    if len(raw) > 4_000_000 or type(expected_total) is not int or expected_total < 1:
        raise ValueError("invalid bounded density input")
    try:
        table = csv.reader(io.StringIO(raw.decode("ascii")), strict=True)
        if next(table) != ["healpix6", "stars"]:
            raise ValueError("unexpected density column names")
        counts = [0] * (12 * nside * nside)
        for row in table:
            if len(row) != 2 or any(not item.isdecimal() for item in row):
                raise ValueError("non-integer or incomplete density record")
            pixel, value = map(int, row)
            if not 0 <= pixel < len(counts) or counts[pixel] or not 1 <= value <= expected_total:
                raise ValueError("duplicate, out-of-range or invalid density record")
            counts[pixel] = value
        if not all(counts) or sum(counts) != expected_total:
            raise ValueError("missing pixels or inconsistent full release source count")
        return counts
    except (UnicodeError, csv.Error, StopIteration) as error:
        raise ValueError("unparsed density CSV") from error


def galactic_latitude(point: Point) -> float:
    ra, dec = map(math.radians, point)
    pole_ra, pole_dec = map(math.radians, (192.85948, 27.12825))
    z = math.sin(dec) * math.sin(pole_dec) + math.cos(dec) * math.cos(pole_dec) * math.cos(
        ra - pole_ra
    )
    return math.degrees(math.asin(max(-1.0, min(1.0, z))))


def boundary_loops(polygons: list[list[Point]]) -> list[list[Point]]:
    # Cancel shared cell edges before tracing the remaining directed boundaries.
    edges: set[tuple[Point, Point]] = set()
    for polygon in polygons:
        if len(polygon) != 4:
            raise ValueError("expected four equal-area cell corners")
        points = [(round(ra % 360, 9) % 360, round(dec, 9)) for ra, dec in polygon]
        for index, start in enumerate(points):
            end = points[(index + 1) % 4]
            if start == end:
                raise ValueError("degenerate cell edge")
            if (end, start) in edges:
                edges.remove((end, start))
            elif (start, end) in edges:
                raise ValueError("duplicate oriented cell")
            else:
                edges.add((start, end))
    outgoing: dict[Point, set[Point]] = {}
    for start, end in edges:
        outgoing.setdefault(start, set()).add(end)
    loops: list[list[Point]] = []
    remaining = len(edges)
    for initial in sorted(outgoing):
        while outgoing[initial]:
            loop = [initial]
            current = initial
            previous: Point | None = None
            while True:
                options = outgoing.get(current, set())
                if not options:
                    raise ValueError("open HEALPix boundary")
                if previous is None or len(options) == 1:
                    end = min(options)
                else:
                    incoming = previous

                    def turn(
                        point: Point, vertex: Point = current, origin: Point = incoming
                    ) -> tuple[float, Point]:
                        scale = math.cos(math.radians(vertex[1]))
                        ax = ((vertex[0] - origin[0] + 180) % 360 - 180) * scale
                        ay = vertex[1] - origin[1]
                        bx = ((point[0] - vertex[0] + 180) % 360 - 180) * scale
                        by = point[1] - vertex[1]
                        return math.atan2(ax * by - ay * bx, ax * bx + ay * by) % (
                            2 * math.pi
                        ), point

                    end = min(options, key=turn)
                options.remove(end)
                remaining -= 1
                loop.append(end)
                previous, current = current, end
                if current == initial:
                    break
                if len(loop) > len(edges) + 1:
                    raise ValueError("unclosed boundary traversal")
            if len(loop) < 4:
                raise ValueError("boundary has fewer than three vertices")
            loops.append(loop)
    if remaining:
        raise ValueError("unconsumed boundary edges")
    return loops


def catalog_header(name: str, *, filled: bool) -> bytes:
    if name not in {"mwf", "mwl"}:
        raise ValueError("unexpected catalog name")
    header = bytearray(1251)
    struct.pack_into("<I", header, 0, 1251)
    header[4:12] = b"CDCLINE1"
    header[12:16] = name.encode().ljust(4, b" ")
    header[16:66] = b"Gaia DR3 star-density Milky Way".ljust(50, b" ")
    struct.pack_into(
        "<ii3d4i", header, 66, 9, 1, 2000.0, 2000.0, 12.0, 1, 0x57282B, 1, 2 if filled else 0
    )
    struct.pack_into("<4i", header, 206, 1, 5, 0, 9)
    struct.pack_into("<4i", header, 426, 4, 4, 0, 1)
    return bytes(header)


def encode_catalog(loops: list[list[Point]]) -> bytes:
    records = bytearray()
    for loop in loops:
        if len(loop) < 4 or loop[0] != loop[-1]:
            raise ValueError("catalog requires closed contour loops")
        for index, (ra, dec) in enumerate(loop):
            if (
                not math.isfinite(ra)
                or not math.isfinite(dec)
                or not 0 <= ra < 360
                or not -90 <= dec <= 90
            ):
                raise ValueError("contour coordinate outside ICRS range")
            operation = 0 if index == 0 else 1 if index == len(loop) - 1 else 2
            records.extend(
                struct.pack(
                    "<IIB",
                    round(ra * 3_600_000) % 1_296_000_000,
                    round((dec + 90) * 3_600_000),
                    operation,
                )
            )
    if not records:
        raise ValueError("empty density contour output")
    return bytes(records)


THRESHOLDS = (10_000, 20_000, 40_000, 80_000, 160_000)
RAW_SHA256 = "27fb7f146d2be9571ef9090edd8e61cc4a1ab1bdb475a67395bcff39698b05da"
OUTPUTS = frozenset(
    {
        "tools/data/milkyway/milkyway.dat",
        "tools/data/milkyway/readme",
        "tools/cat/milkyway/Readme.txt",
        "tools/cat/milkyway/mwf.hdr",
        "tools/cat/milkyway/mwf.dat",
        "tools/cat/milkyway/mwl.hdr",
        "tools/cat/milkyway/mwl.dat",
    }
)


def generate(raw: bytes) -> dict[str, bytes]:
    if hashlib.sha256(raw).hexdigest() != RAW_SHA256:
        raise ValueError("recorded Gaia DR3 aggregate input checksum differs")
    counts = read_density(raw, nside=64, expected_total=1_811_709_771)
    selected = [
        pixel
        for pixel, count in enumerate(counts)
        if count >= THRESHOLDS[0] and abs(galactic_latitude(cell_center(64, pixel))) <= 20
    ]
    if not selected:
        raise ValueError("empty Galactic-plane density selection")
    dots = ["0.600000"]
    for pixel in selected:
        ra, dec = cell_center(64, pixel)
        intensity = min(84, max(3, round(12 * math.log2(counts[pixel] / THRESHOLDS[0])) + 3))
        dots.append(f"{ra / 15:.9f} {dec:.9f} {intensity}")
    contours: list[list[Point]] = []
    for threshold in THRESHOLDS:
        polygons = [cell_corners(64, pixel) for pixel in selected if counts[pixel] >= threshold]
        loops = boundary_loops(polygons)
        if not loops:
            raise ValueError("empty recorded density contour level")
        contours.extend(loops)
    binary = encode_catalog(contours)
    notice = (
        "SPDX-License-Identifier: CC-BY-SA-3.0-IGO\n"
        "SPDX-FileCopyrightText: ESA/Gaia/DPAC\n"
        "SPDX-FileCopyrightText: 2026 catoastro contributors\n\n"
        "Gaia DR3 star-density Milky Way visualization\n"
        "Credit: ESA/Gaia/DPAC. Data from the European Space Agency mission Gaia,\n"
        "processed by the Gaia Data Processing and Analysis Consortium (DPAC).\n"
        "https://www.cosmos.esa.int/web/gaia/data-release-3\n"
        "Adaptation: catoastro order-6 equal-area count map, logarithmic dot shading\n"
        "and nested isodensity contours within 20 degrees of the Galactic plane.\n"
        "This visualizes observed source counts, not a photographic brightness map.\n"
        "Original all-sky aggregation: 49,152 cells, 1,811,709,771 sources; no magnitude cut.\n"
        "Count thresholds per cell: 10000,20000,40000,80000,160000.\n"
        "The 0.6 degree display dots slightly overlap; the contours trace cell edges.\n"
        "Output adaptations: Creative Commons Attribution-ShareAlike 3.0 IGO.\n"
        "https://creativecommons.org/licenses/by-sa/3.0/igo/\n"
        "Raw counts, exact query, input hashes and offline generator are included\n"
        "in corresponding source. See data/gaia-density-input.json and\n"
        "tools/data_pipeline/gaia_density.py. No PP3, Mellinger or Mourao data used.\n"
    ).encode("ascii")
    return {
        "tools/data/milkyway/milkyway.dat": ("\n".join(dots) + "\n").encode("ascii"),
        "tools/data/milkyway/readme": notice,
        "tools/cat/milkyway/Readme.txt": notice,
        "tools/cat/milkyway/mwf.hdr": catalog_header("mwf", filled=True),
        "tools/cat/milkyway/mwf.dat": binary,
        "tools/cat/milkyway/mwl.hdr": catalog_header("mwl", filled=False),
        "tools/cat/milkyway/mwl.dat": binary,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    source = root / "data/sources/gaia-dr3-density-order6.csv"
    outputs = generate(source.read_bytes())
    if set(outputs) != OUTPUTS:
        raise ValueError("unexpected generated output path set")
    # Validate every target before writing any asset.
    for name in outputs:
        target = root / name
        if target.is_symlink() or not target.resolve().is_relative_to(root):
            raise ValueError("unsafe generated output path")
    if args.write:
        for name, data in outputs.items():
            target = root / name
            target.parent.mkdir(parents=True, exist_ok=True)
            temporary = target.with_name(target.name + ".gaia-tmp")
            if temporary.exists() or temporary.is_symlink():
                raise ValueError("unexpected existing generation temporary")
            temporary.write_bytes(data)
            temporary.chmod(0o644)
            temporary.replace(target)
    else:
        for name, data in outputs.items():
            if (root / name).read_bytes() != data:
                raise ValueError("generated Gaia output differs: " + name)
    print(
        json.dumps(
            {
                "result": "pass",
                "outputs": len(outputs),
                "sources": 1_811_709_771,
                "pixels": 49_152,
                "sha256": {
                    name: hashlib.sha256(data).hexdigest() for name, data in outputs.items()
                },
            },
            sort_keys=True,
        )
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
