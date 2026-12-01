# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Convert original d3-celestial label positions to the chart's Latin label table."""

from __future__ import annotations

import hashlib
import json
import re
from collections import Counter
from decimal import Decimal
from pathlib import Path

SOURCE = Path("data/sources/constellations/label-positions.tsv")
OUTPUT = Path("tools/data/constellation/constlabel.cla")
FULL_CIRCLE = Decimal(360)


def build(root: Path) -> str:
    metadata = json.loads((root / SOURCE.parent / "labels-snapshot.json").read_text())
    data = (root / SOURCE).read_bytes()
    if hashlib.sha256(data).hexdigest() != metadata["positions_sha256"]:
        raise ValueError("constellation label snapshot hash differs")
    labels = []
    for line in data.decode("utf-8").splitlines():
        code, name, ra, dec = line.split("\t")
        name = " ".join(name.split()).replace(" Maior", " Major")
        longitude, latitude = Decimal(ra), Decimal(dec)
        if not re.fullmatch(r"[A-Z][a-zA-Z]{2}", code) or not all(
            char.isalpha() or char == " " for char in name
        ):
            raise ValueError("invalid constellation designation")
        if not -180 <= longitude <= 180 or not -90 <= latitude <= 90:
            raise ValueError("invalid constellation coordinates")
        hours = ((longitude + FULL_CIRCLE) % FULL_CIRCLE) / 15
        labels.append((code, hours, latitude, name))
    counts = Counter(code for code, _, _, _ in labels)
    if len(labels) != metadata["placements"] or len(counts) != 88 or counts["Ser"] != 2:
        raise ValueError("incomplete constellation labels")
    serpens = iter(("Caput", "Cauda"))
    output = [
        "; Preferred source is data/sources/constellations/label-positions.tsv",
        "; Original d3-celestial label positions and official Latin names",
    ]
    for code, hours, latitude, name in sorted(labels):
        if code == "Ser":
            name += " " + next(serpens)
        output.append(f"{hours:.6f} ; {latitude:+.6f} ; {code} ; {name}")
    return "\n".join(output) + "\n"


if __name__ == "__main__":
    root = Path.cwd()
    (root / OUTPUT).write_text(build(root), encoding="utf-8")
