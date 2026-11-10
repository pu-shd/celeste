# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Deterministic fixed-width Catgen inputs; never execute the converter here.

The public project interface is defined by the application's project reader.
Gaia IDs use19-character text fields so search keys retain every digit.
Output region index0 selects50 files; the BSC IDs fit the binary integer format.
"""

from __future__ import annotations

import configparser
import io
import re
from collections.abc import Sequence
from dataclasses import dataclass

from tools.data_pipeline.free_stars import Star

LAYOUT = (
    (2, 19),  # identifier
    (0, 20),  # RA degrees
    (1, 20),  # declination degrees
    (8, 18),  # proper motion RA*cos(dec), mas/year
    (9, 18),  # proper motion dec, mas/year
    (11, 18),  # parallax mas
    (3, 12),  # measured G or V, never relabeled across bands
    (5, 12),  # Gaia BP
    (6, 12),  # Gaia RP
    (12, 100),  # source name/variable ID and unknown-observation flags
)


@dataclass(frozen=True)
class EncodedCatalog:
    project: str
    rows: str


def _filename(value: str) -> str:
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,63}", value) or value in {".", ".."}:
        raise ValueError("catalog file names must be simple relative components")
    return value


def _numeric(value: float | None, width: int) -> str:
    text = "" if value is None else f"{value:.9f}"
    if len(text) > width:
        raise ValueError("star observation overflows its fixed-width field")
    return text.rjust(width)


def encode_catalog(
    stars: Sequence[Star], *, name: str, title: str, input_name: str, output_name: str
) -> EncodedCatalog:
    if not stars or len(stars) > 100000 or len({star.identifier for star in stars}) != len(stars):
        raise ValueError("catalog input is empty, oversized or has duplicate identifiers")
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9]{0,3}", name):
        raise ValueError("Catgen short names must fit its four-byte header")
    if not title.isascii() or not 1 <= len(title) <= 50 or any(ord(c) < 32 for c in title):
        raise ValueError("invalid catalog title")
    input_name, output_name = _filename(input_name), _filename(output_name)
    source = stars[0].source
    epoch = {"gaia-dr3": 2016, "bsc5": 2000}[source]
    if any(star.source != source or star.epoch != epoch for star in stars):
        raise ValueError("catalog mixes origins or reference epochs")
    indices = {}
    position = 1
    for index, width in LAYOUT:
        indices[index] = (position, width)
        position += width
    rows = []
    for star in sorted(stars, key=lambda row: int(row.identifier)):
        flags = []
        for label, value in (
            ("PM", star.pmra),
            ("PARALLAX", star.parallax),
            ("BP", star.bp),
            ("RP", star.rp),
        ):
            if value is None:
                flags.append("NO_" + label)
        description = " ".join(part for part in (star.name, star.variable, *flags) if part)
        if (
            not description.isascii()
            or len(description) > 100
            or any(ord(c) < 32 for c in description)
        ):
            raise ValueError("unrepresentable star description")
        for magnitude in (star.magnitude, star.bp, star.rp):
            if magnitude is not None and not -32.768 <= magnitude < 32.767:
                raise ValueError("magnitude exceeds Catgen's millimagnitude field")
        values: dict[int, str] = {2: star.identifier, 12: description}
        for index, value in (
            (0, star.ra),
            (1, star.dec),
            (8, star.pmra),
            (9, star.pmdec),
            (11, star.parallax),
            (3, star.magnitude),
            (5, star.bp),
            (6, star.rp),
        ):
            values[index] = _numeric(value, indices[index][1])
        row = "".join(values[index].ljust(width) for index, width in LAYOUT)
        if len(row) != position - 1:
            raise ValueError("inconsistent fixed-width catalog record")
        rows.append(row)
    config = configparser.ConfigParser()
    config["Page1"] = {
        "binarycat": "0",
        "type": "0",
        "shortname": name,
        "longname": title,
        "numfiles": "1",
        "inputfiles0": input_name,
        "caturl": "",
    }
    config["Page2"] = {
        "ratype": "3",
        "dectype": "1",
        "equinox": "2000",
        "epoch": str(epoch),
        "magmax": "8" if source == "gaia-dr3" else "6.5",
        "identifierformat": "0" if source == "gaia-dr3" else "1",
        "highprecpm": "1",
    }
    fields = {"numitem": "33", "idprefix": "1"}
    labels = {
        0: "RA",
        1: "DEC",
        2: "Gaia DR3" if source == "gaia-dr3" else "HR",
        3: "mG" if source == "gaia-dr3" else "mV",
        5: "mBP",
        6: "mRP",
        8: "pmRA",
        9: "pmDE",
        11: "px",
        12: "source/flags",
    }
    for index in range(41):
        enabled = index in indices and (source == "gaia-dr3" or index not in {5, 6, 11})
        start, width = indices.get(index, (0, 0))
        fields.update(
            {
                f"field{index}": "1" if enabled else "0",
                f"label{index + 1}": labels.get(index, ""),
                f"fieldindex{index}": str(start),
                f"fieldlength{index}": str(width),
                f"calcA{index}": "0.001" if index in {8, 9, 11} else "1",
                f"calcB{index}": "0",
            }
        )
    for index in range(1, 11):
        fields[f"altname{index}"] = "0"
        fields[f"altprefix{index}"] = "0"
    config["Page3"] = fields
    config["Page4"] = {
        "numfile": "0",
        "ouputdir": output_name + "/",
        "index": "1",
        "altindex": "0",
        "prefname": "0",
        "append": "0",
    }
    stream = io.StringIO()
    config.write(stream, space_around_delimiters=False)
    return EncodedCatalog(stream.getvalue(), "\n".join(rows) + "\n")
