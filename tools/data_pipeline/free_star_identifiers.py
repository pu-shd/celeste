# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Identifier-only associations for existing HR references and free observations.

The research BSC observations used for matching are not exported. The output
contains only already-used HR keys and Gaia IDs or approved supplement IDs.
"""

from __future__ import annotations

from collections.abc import Sequence, Set
from dataclasses import dataclass

from tools.data_pipeline.free_stars import Star, find_matches


@dataclass(frozen=True)
class IdentifierMap:
    text: str
    required_count: int
    alias_count: int
    unavailable: tuple[int, ...]


def build_identifiers(
    gaia: Sequence[Star],
    bright: Sequence[Star],
    *,
    required: Set[int],
    optional: Set[int],
    supplement: Set[int],
) -> IdentifierMap:
    references = required | optional
    if not references or any(
        type(hr) is not int or not 1 <= hr <= 9110 for hr in references | supplement
    ):
        raise ValueError("invalid existing HR reference")
    if (
        not gaia
        or not bright
        or any(
            star.source != "gaia-dr3" or star.epoch != 2016 or star.magnitude > 8 for star in gaia
        )
        or any(
            star.source != "bsc5" or star.epoch != 2000 or star.magnitude > 6.5 for star in bright
        )
    ):
        raise ValueError("identifier association inputs violate the default catalog contract")
    by_hr = {int(star.identifier): star for star in bright}
    if not supplement <= by_hr.keys() or len(supplement) > 70:
        raise ValueError("supplement is outside the limited reviewed facts")
    matched = find_matches(gaia, bright)
    if any(matched[str(hr)] for hr in supplement):
        raise ValueError("supplement must fill only measured Gaia gaps")
    rows = ["FREE_STAR_IDENTIFIERS_V1"]
    unavailable = []
    for hr in sorted(references):
        counterparts = matched.get(str(hr), [])
        if counterparts:
            origin, identifier = "gaia-dr3", counterparts[0].source_id
        elif hr in supplement:
            origin, identifier = "bsc5", str(hr)
        else:
            unavailable.append(hr)
            continue
        rows.append(f"HR{hr}\t{origin}\t{identifier}")
    if required & set(unavailable):
        raise ValueError("a required constellation endpoint has no free observation")
    return IdentifierMap("\n".join(rows) + "\n", len(required), len(rows) - 1, tuple(unavailable))
