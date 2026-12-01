# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Extract the unaltered Sun-to-SSB coefficients from the pinned NAIF DE440s."""

from __future__ import annotations

import argparse
import hashlib
import json
import struct
from pathlib import Path

RECORD_SIZE = 1024
WORD_SIZE = 8
SUMMARY = struct.Struct("<2d6i")
RECIPE = Path("data/ephemerides/sun-de440s.json")
OUTPUT = Path("tools/data/spice_eph/navceleste-sun-de440s.bsp")
SUN_SSB_ICRF_TYPE2 = (10, 0, 1, 2)
CREDITS = (
    "Created by NavCeleste contributors, 2026.",
    "Source: public NAIF DE440s. Sun (10) relative to the solar-system barycenter (0).",
    "The Chebyshev coefficients and time bounds from DE440s are unchanged.",
)


def read_sun(source: bytes) -> tuple[float, float, bytes]:
    if (
        len(source) % RECORD_SIZE
        or source[:8] != b"DAF/SPK "
        or source[88:96] != b"LTL-IEEE"
        or struct.unpack_from("<2i", source, 8) != (2, 6)
    ):
        raise ValueError("expected fixed-width little-endian JPL SPK")
    forward, backward, free = struct.unpack_from("<3i", source, 76)
    if forward != backward or not 2 <= forward < len(source) // RECORD_SIZE:
        raise ValueError("unexpected DAF summary record layout")
    summary = (forward - 1) * RECORD_SIZE
    following, preceding, count = struct.unpack_from("<3d", source, summary)
    if following or preceding or not 1 <= count <= 25 or count != int(count):
        raise ValueError("invalid SPK summary chain")
    segments = [
        SUMMARY.unpack_from(source, summary + 24 + i * SUMMARY.size) for i in range(int(count))
    ]
    matches = [entry for entry in segments if entry[2:6] == SUN_SSB_ICRF_TYPE2]
    if len(matches) != 1:
        raise ValueError("expected exactly one Sun/SSB type 2 segment")
    start, end, _, _, _, _, first_word, last_word = matches[0]
    if (
        not start < end
        or not ((forward + 1) * RECORD_SIZE // WORD_SIZE + 1 <= first_word <= last_word < free)
        or last_word * WORD_SIZE > len(source)
    ):
        raise ValueError("invalid Sun SPK data addresses")
    return start, end, source[(first_word - 1) * WORD_SIZE : last_word * WORD_SIZE]


def extract(source: bytes) -> bytes:
    start, end, coefficients = read_sun(source)
    header = bytearray(source[:RECORD_SIZE])
    header[16:76] = b"NavCeleste DE440s Sun extraction".ljust(60)
    comment = ("\0".join(CREDITS).encode("ascii") + b"\x00\x04").ljust(1000) + bytes(24)
    summary_record = 3  # File record, one comment record, then summary and name.
    first_word = 4 * RECORD_SIZE // WORD_SIZE + 1
    last_word = first_word + len(coefficients) // WORD_SIZE - 1
    struct.pack_into("<3i", header, 76, summary_record, summary_record, last_word + 1)
    descriptor = struct.pack("<3d", 0.0, 0.0, 1.0) + SUMMARY.pack(
        start, end, *SUN_SSB_ICRF_TYPE2, first_word, last_word
    )
    name = b"NavCeleste Sun/SSB from DE440s".ljust(RECORD_SIZE)
    pad = bytes((-len(coefficients)) % RECORD_SIZE)
    return (
        bytes(header) + comment + descriptor.ljust(RECORD_SIZE, b"\0") + name + coefficients + pad
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", required=True, type=Path)
    args = parser.parse_args()
    recipe = json.loads(RECIPE.read_text())
    source = args.source.read_bytes()
    if hashlib.sha256(source).hexdigest() != recipe["source_sha256"]:
        raise ValueError("NAIF DE440s input hash differs")
    kernel = extract(source)
    if hashlib.sha256(kernel).hexdigest() != recipe["sha256"] or len(kernel) != recipe["size"]:
        raise ValueError("generated Sun kernel differs from the reviewed identity")
    OUTPUT.write_bytes(kernel)


if __name__ == "__main__":
    main()
