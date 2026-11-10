# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Compare actual native reader observations with every converter input row."""

from __future__ import annotations

import math
import re
from collections.abc import Sequence
from typing import TypedDict

from tools.data_pipeline.free_stars import Star


class NativeCatalogEvidence(TypedDict):
    result: str
    records: int
    source: str
    epoch: float
    band: str
    max_position_error_deg: float
    max_encoded_position_error_deg: float
    max_magnitude_error: float
    max_motion_error_arcsec_year: float
    max_parallax_error_arcsec: float


def validate_native_records(text: str, stars: Sequence[Star]) -> NativeCatalogEvidence:
    if not stars or len(stars) > 100000:
        raise ValueError("native evidence needs a bounded nonempty input")
    source, epoch, band = stars[0].source, stars[0].epoch, stars[0].band
    expected = {star.identifier: star for star in stars}
    if len(expected) != len(stars) or any(
        (star.source, star.epoch, star.band) != (source, epoch, band) for star in stars
    ):
        raise ValueError("ambiguous native evidence input")
    prefix = "Gaia DR3" if source == "gaia-dr3" else "HR"
    seen = set()
    summaries = 0
    max_position = max_encoded_position = max_magnitude = max_motion = max_parallax = 0.0
    for line in text.splitlines():
        if line == f"PASS: native free star records={len(stars)}":
            summaries += 1
            continue
        fields = line.split("\t")
        if summaries or len(fields) != 11 or fields[0] != "STAR":
            raise ValueError("missing, truncated or unparsed native record evidence")
        match = re.fullmatch(re.escape(prefix) + r"\s+([1-9][0-9]{0,18})", fields[1].strip())
        if match is None or match[1] not in expected or match[1] in seen:
            raise ValueError("wrong, duplicate or unexpected native identifier")
        star = expected[match[1]]
        seen.add(star.identifier)
        try:
            values = [float(value) for value in fields[2:10]]
        except ValueError as error:
            raise ValueError("unparsed native observation") from error
        if any(not math.isfinite(value) for value in values):
            raise ValueError("non-finite native observation")
        wanted = [
            round(float(f"{star.ra:.9f}") * 3600000) / 3600000,
            round((float(f"{star.dec:.9f}") + 90) * 3600000) / 3600000 - 90,
            star.magnitude,
            (star.pmra or 0) / 1000,
            (star.pmdec or 0) / 1000,
            (star.parallax or 0) / 1000,
            star.bp if star.bp is not None else 99,
            star.rp if star.rp is not None else 99,
        ]
        errors = [abs(actual - target) for actual, target in zip(values, wanted, strict=True)]
        # RA wraps at360. Native positions are degrees, motions/parallax arcseconds.
        errors[0] = min(errors[0], abs(errors[0] - 360))
        limits = [
            1e-8,
            1e-8,
            0.00101,
            max(1e-6, abs(wanted[3]) * 2e-7),
            max(1e-6, abs(wanted[4]) * 2e-7),
            max(1e-6, abs(wanted[5]) * 2e-7),
            0.00101,
            0.00101,
        ]
        if any(error > limit for error, limit in zip(errors, limits, strict=True)):
            raise ValueError(
                "native observation differs from its recorded input: " + star.identifier
            )
        comment = fields[10].strip()
        for flag, value in (
            ("PM", star.pmra),
            ("PARALLAX", star.parallax),
            ("BP", star.bp),
            ("RP", star.rp),
        ):
            if ("NO_" + flag in comment.split()) != (value is None):
                raise ValueError("unknown-observation flag changed in native catalog")
        if any(value and value not in comment for value in (star.name, star.variable)):
            raise ValueError("native catalog lost the input star name")
        original_ra_error = abs(values[0] - star.ra)
        original_ra_error = min(original_ra_error, abs(original_ra_error - 360))
        original_dec_error = abs(values[1] - star.dec)
        # pu_catgen.PutRecCard(round(angle*3600000)) and gcatunit reverse this exactly.
        # Nine-decimal ASCII input contributes at most0.0000000005 degree.
        if max(original_ra_error, original_dec_error) > 0.5 / 3600000 + 5.1e-10:
            raise ValueError("native position exceeds the format's half-milliarcsecond bound")
        max_position = max(max_position, original_ra_error, original_dec_error)
        max_encoded_position = max(max_encoded_position, *errors[:2])
        max_magnitude = max(max_magnitude, errors[2], *errors[6:])
        max_motion = max(max_motion, *errors[3:5])
        max_parallax = max(max_parallax, errors[5])
    if summaries != 1 or seen != set(expected):
        raise ValueError("native evidence omits records or the explicit success summary")
    return {
        "result": "pass",
        "records": len(seen),
        "source": source,
        "epoch": epoch,
        "band": band,
        "max_position_error_deg": max_position,
        "max_encoded_position_error_deg": max_encoded_position,
        "max_magnitude_error": max_magnitude,
        "max_motion_error_arcsec_year": max_motion,
        "max_parallax_error_arcsec": max_parallax,
    }
