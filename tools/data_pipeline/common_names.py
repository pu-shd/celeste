# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Build the default object lookup tables from approved star and nebula names."""

from __future__ import annotations

import hashlib
import json
from collections import Counter
from decimal import Decimal
from pathlib import Path

WGSN = Path("data/sources/iau-wgsn")
OPENNGC = Path("tools/cat/openngc/src/NGC.csv")
IDENTIFIERS = Path("data/stars/identifiers.tsv")
OUTPUT = Path("tools/data/common_names")


def star_names(data: bytes, identifiers: str) -> str:
    available = {int(line.split("\t", 1)[0][2:]) for line in identifiers.splitlines()[1:]}
    rows = []
    for row in data.decode("utf-8").splitlines():
        identifier, name = row.split("\t")
        number = int(identifier)
        if not 1 <= number <= 9110 or not name or not name.isprintable():
            raise ValueError("invalid IAU standard name")
        if number in available:
            rows.append((name, number))
    if len({number for _, number in rows}) != len(rows):
        raise ValueError("duplicate Bright Star Catalogue identifier")
    return "".join(f"{number:6d}   {name}\n" for name, number in sorted(rows))


def sexagesimal(value: str, limit: int) -> Decimal:
    major, minute, second = (Decimal(part) for part in value.split(":"))
    result = abs(major) + minute / 60 + second / 3600
    if not 0 <= minute < 60 or not 0 <= second < 60 or result > limit:
        raise ValueError("invalid OpenNGC coordinate")
    return -result if value.startswith("-") else result


def nebula_names(data: bytes) -> str:
    first, *lines = data.decode("latin-1").splitlines()
    ra_start, dec_start, const_start = (first.index(label) for label in ("RA", "Dec", "Const"))
    name_start, name_end = (first.index(label) for label in ("Common names", "NED notes"))
    records = []
    for line in lines:
        names = line[name_start:name_end].strip()
        if not names:
            continue
        ra = sexagesimal(line[ra_start:dec_start].strip(), 24)
        dec = sexagesimal(line[dec_start:const_start].strip(), 90)
        object_id = line[:16].strip()
        for name in names.split(","):
            label = name.strip()
            if not label or not label.isprintable() or ";" in label:
                raise ValueError("invalid OpenNGC label")
            records.append((label, object_id, ra, dec))
    counts = Counter(label for label, _, _, _ in records)
    output = []
    for label, object_id, ra, dec in sorted(records):
        if counts[label] > 1:
            label += f" ({object_id})"
        output.append(f"{ra:.8f} ; {dec:+.8f} ; {label}\n")
    return "".join(output)


def build(root: Path) -> dict[str, str]:
    metadata = json.loads((root / WGSN / "names-snapshot.json").read_text())
    stars = (root / WGSN / "standard-hr-names.tsv").read_bytes()
    nebulae = (root / OPENNGC).read_bytes()
    if (
        hashlib.sha256(stars).hexdigest() != metadata["selected_sha256"]
        or stars.count(b"\n") != metadata["selected_rows"]
        or hashlib.sha256(nebulae).hexdigest() != metadata["openngc_sha256"]
    ):
        raise ValueError("common name input differs from its reviewed identity")
    return {
        "StarsNames.txt": star_names(stars, (root / IDENTIFIERS).read_text()),
        "NebulaNames.txt": nebula_names(nebulae),
    }


if __name__ == "__main__":
    root = Path.cwd()
    for name, content in build(root).items():
        (root / OUTPUT / name).write_text(content, encoding="utf-8")
