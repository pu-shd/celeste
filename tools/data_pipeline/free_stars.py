# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Validated free star observations and same-epoch counterpart measurements.

Gaia DR3 positions retain epoch2016, including position-only solutions. BSC
positions are propagated from2000 before matching; unknown Gaia motion must
never make a2016 observation masquerade as an epoch2000 position.
"""

from __future__ import annotations

import csv
import math
from collections import defaultdict
from collections.abc import Sequence
from dataclasses import dataclass
from itertools import product
from pathlib import Path

MAS_PER_RADIAN = 180 / math.pi * 3600 * 1000
GAIA_FIELDS = (
    "source_id",
    "ra",
    "dec",
    "ref_epoch",
    "pmra",
    "pmdec",
    "parallax",
    "phot_g_mean_mag",
    "phot_bp_mean_mag",
    "phot_rp_mean_mag",
)


@dataclass(frozen=True)
class Star:
    source: str
    identifier: str
    ra: float
    dec: float
    epoch: float
    pmra: float | None  # milliarcsec/year; includes cos(dec)
    pmdec: float | None
    magnitude: float
    band: str
    parallax: float | None = None  # negative measured parallaxes are preserved
    bp: float | None = None
    rp: float | None = None
    name: str = ""
    variable: str = ""

    def __post_init__(self) -> None:
        if self.source not in {"gaia-dr3", "bsc5"}:
            raise ValueError("default catalog accepts only Gaia DR3 and the factual BSC subset")
        if (
            not self.identifier.isascii()
            or not self.identifier.isdecimal()
            or len(self.identifier) > 19
            or not 0 < int(self.identifier) < 2**63
            or str(int(self.identifier)) != self.identifier
        ):
            raise ValueError("invalid star identifier")
        if self.source == "bsc5" and int(self.identifier) > 9110:
            raise ValueError("BSC identifier is outside the published catalog")
        if self.band != {"gaia-dr3": "G", "bsc5": "V"}[self.source]:
            raise ValueError("photometric band does not match its observation source")
        if (
            not all(
                math.isfinite(value) for value in (self.ra, self.dec, self.epoch, self.magnitude)
            )
            or not 0 <= self.ra < 360
            or not -90 <= self.dec <= 90
            or not -10 <= self.magnitude <= 40
        ):
            raise ValueError("invalid star position, epoch or magnitude")
        if (self.pmra is None) != (self.pmdec is None):
            raise ValueError("partial proper-motion pair")
        for value in (self.pmra, self.pmdec, self.parallax, self.bp, self.rp):
            if value is not None and not math.isfinite(value):
                raise ValueError("non-finite observation")


def _vector(ra: float, dec: float) -> tuple[float, float, float]:
    alpha, delta = math.radians(ra), math.radians(dec)
    return math.cos(delta) * math.cos(alpha), math.cos(delta) * math.sin(alpha), math.sin(delta)


def position_at_epoch(star: Star, epoch: float) -> tuple[float, float]:
    if not math.isfinite(epoch):
        raise ValueError("invalid match epoch")
    if epoch == star.epoch:
        return star.ra, star.dec
    if star.pmra is None or star.pmdec is None:
        raise ValueError("cannot propagate an observation with unknown proper motion")
    alpha, delta = math.radians(star.ra), math.radians(star.dec)
    direction = _vector(star.ra, star.dec)
    east = (-math.sin(alpha), math.cos(alpha), 0.0)
    north = (
        -math.sin(delta) * math.cos(alpha),
        -math.sin(delta) * math.sin(alpha),
        math.cos(delta),
    )
    dt = (epoch - star.epoch) / MAS_PER_RADIAN
    moved = [direction[i] + dt * (star.pmra * east[i] + star.pmdec * north[i]) for i in range(3)]
    norm = math.sqrt(sum(value * value for value in moved))
    return math.degrees(math.atan2(moved[1], moved[0])) % 360, math.degrees(
        math.asin(moved[2] / norm)
    )


@dataclass(frozen=True)
class Counterpart:
    star: Star
    separation_arcsec: float

    @property
    def source_id(self) -> str:
        return self.star.identifier


def find_matches(
    gaia: Sequence[Star],
    bright: Sequence[Star],
    *,
    radius_arcsec: float = 30,
    epoch: float = 2016,
) -> dict[str, list[Counterpart]]:
    if not math.isfinite(radius_arcsec) or not 0 < radius_arcsec <= 3600:
        raise ValueError("invalid counterpart radius")
    if any(star.source != "gaia-dr3" for star in gaia) or any(
        star.source != "bsc5" for star in bright
    ):
        raise ValueError("counterpart inputs have the wrong origin")
    if len({star.identifier for star in gaia}) != len(gaia) or len(
        {star.identifier for star in bright}
    ) != len(bright):
        raise ValueError("duplicate counterpart identifiers")
    chord = 2 * math.sin(math.radians(radius_arcsec / 3600) / 2)
    cell_size = chord * 2
    cells: dict[tuple[int, ...], list[tuple[Star, tuple[float, float, float]]]] = defaultdict(list)

    def cell(vector: tuple[float, float, float]) -> tuple[int, ...]:
        return tuple(math.floor((value + 1) / cell_size) for value in vector)

    for star in gaia:
        vector = _vector(*position_at_epoch(star, epoch))
        cells[cell(vector)].append((star, vector))
    results: dict[str, list[Counterpart]] = {}
    for target in bright:
        vector = _vector(*position_at_epoch(target, epoch))
        center = cell(vector)
        matches = []
        for delta in product((-1, 0, 1), repeat=3):
            key = tuple(center[i] + delta[i] for i in range(3))
            for candidate, point in cells.get(key, ()):
                distance = math.sqrt(sum((point[i] - vector[i]) ** 2 for i in range(3)))
                if distance <= chord * (1 + 1e-12):
                    angle = 2 * math.asin(min(1, distance / 2))
                    matches.append(Counterpart(candidate, math.degrees(angle) * 3600))
        results[target.identifier] = sorted(
            matches, key=lambda item: (item.separation_arcsec, item.source_id)
        )
    return results


def _number(text: str) -> float:
    value = float(text)
    if not math.isfinite(value):
        raise ValueError("non-finite Gaia observation")
    return value


def _optional(text: str) -> float | None:
    return _number(text) if text.strip() else None


def read_gaia_csv(path: Path, *, max_g: float = 8) -> list[Star]:
    if not math.isfinite(max_g) or not -10 <= max_g <= 8:
        raise ValueError("invalid default Gaia magnitude limit")
    stars = []
    seen: set[str] = set()
    with path.open(newline="", encoding="utf-8") as stream:
        reader = csv.DictReader(stream)
        if (
            reader.fieldnames is None
            or set(reader.fieldnames) != set(GAIA_FIELDS)
            or len(reader.fieldnames) != len(GAIA_FIELDS)
        ):
            raise ValueError("Gaia query fields differ from the pinned input contract")
        for row in reader:
            if set(row) != set(GAIA_FIELDS) or any(value is None for value in row.values()):
                raise ValueError("incomplete Gaia CSV row")

            star = Star(
                "gaia-dr3",
                row["source_id"],
                _number(row["ra"]),
                _number(row["dec"]),
                _number(row["ref_epoch"]),
                _optional(row["pmra"]),
                _optional(row["pmdec"]),
                _number(row["phot_g_mean_mag"]),
                "G",
                _optional(row["parallax"]),
                _optional(row["phot_bp_mean_mag"]),
                _optional(row["phot_rp_mean_mag"]),
            )
            if star.identifier in seen or star.epoch != 2016 or star.magnitude > max_g:
                raise ValueError("duplicate Gaia ID, wrong release epoch or magnitude selection")
            seen.add(star.identifier)
            stars.append(star)
            if len(stars) > 100000:
                raise ValueError("default catalog input exceeds its compact size bound")
    if not stars:
        raise ValueError("empty Gaia input is not a successful measurement")
    return stars
