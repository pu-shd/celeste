# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Convert reviewed constellation figures and J2000 borders to chart inputs."""

from __future__ import annotations

import hashlib
import json
import re
from decimal import Decimal
from itertools import pairwise
from pathlib import Path

SOURCE = Path("data/sources/constellations")
OUTPUT = Path("tools/data/constellation")
IDENTIFIERS = Path("data/stars/identifiers.tsv")
FIGURES = ("DefaultConstL.cln", "IAU_ConstL.cln")


def figure_lines(source: str, identifiers: str) -> str:
    available = {int(line.split("\t", 1)[0][2:]) for line in identifiers.splitlines()[1:]}
    lines: list[tuple[str, int, int]] = []
    for line in source.splitlines():
        if not line or line.startswith("#"):
            continue
        code, count, *numbers = line.split()
        if not re.fullmatch(r"[A-Za-z]{3}", code) or len(numbers) != int(count):
            raise ValueError("invalid constellation figure")
        stars = [int(number) for number in numbers]
        if not all(1 <= number <= 9110 for number in stars):
            raise ValueError("invalid constellation figure star number")
        lines.extend(
            (code.upper(), first, last)
            for first, last in pairwise(stars)
            if first in available and last in available and first != last
        )
    if len({code for code, _, _ in lines}) != 88:
        raise ValueError("constellation figure selection does not cover all 88 constellations")
    header = "; Marc van der Sluys constellation figures, CC BY 4.0\n"
    return header + "".join(f"{code} {first} {second}\n" for code, first, second in lines)


def boundary_lines(source: bytes) -> str:
    document = json.loads(source, parse_float=Decimal)
    output = []
    parts = 0
    constellations = set()
    for feature in document["features"]:
        shape = feature["geometry"]
        if shape["type"] != "MultiLineString":
            raise ValueError("unknown constellation border geometry")
        constellations.update(feature["properties"]["ids"].split(","))
        for part in shape["coordinates"]:
            parts += 1
            if len(part) < 2:
                raise ValueError("incomplete constellation border")
            for longitude, latitude in part:
                if not -180 <= longitude <= 180 or not -90 <= latitude <= 90:
                    raise ValueError("out-of-range J2000 boundary coordinate")
                hours = ((Decimal(longitude) + 360) % 360) / 15
                output.append(f"{hours:.7f} {latitude:+.7f} B{parts:04d}\n")
    if len(constellations) != 88 or not output:
        raise ValueError("constellation boundaries do not cover all 88 constellations")
    return "".join(output)


def build(root: Path) -> dict[str, str]:
    source = root / SOURCE
    snapshot = json.loads((source / "geometry-snapshot.json").read_text())
    data = {}
    for name in ("figure-lines.dat", "borders-j2000.geojson"):
        content = (source / name).read_bytes()
        if hashlib.sha256(content).hexdigest() != snapshot[name]["sha256"]:
            raise ValueError(f"constellation input hash differs: {name}")
        data[name] = content
    figures = figure_lines(
        data["figure-lines.dat"].decode("utf-8"), (root / IDENTIFIERS).read_text()
    )
    return {name: figures for name in FIGURES} | {
        "constb.cby": boundary_lines(data["borders-j2000.geojson"])
    }


if __name__ == "__main__":
    root = Path.cwd()
    for name, content in build(root).items():
        (root / OUTPUT / name).write_text(content, encoding="ascii")
