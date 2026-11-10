# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import pytest

from tools.data_pipeline.free_star_identifiers import build_identifiers
from tools.data_pipeline.free_stars import Star


def observations() -> tuple[list[Star], list[Star]]:
    gaia = [Star("gaia-dr3", "1234567890123456789", 10, 20, 2016, 0, 0, 5, "G")]
    bright = [
        Star("bsc5", str(hr), ra, 20, 2000, 0, 0, 4, "V")
        for hr, ra in ((10, 10), (20, 20), (30, 30))
    ]
    return gaia, bright


def test_hr_associations_export_identifiers_without_copying_research_observations() -> None:
    gaia, bright = observations()
    result = build_identifiers(gaia, bright, required={10, 20}, optional={30}, supplement={20})
    assert result.text == (
        "FREE_STAR_IDENTIFIERS_V1\nHR10\tgaia-dr3\t1234567890123456789\nHR20\tbsc5\t20\n"
    )
    assert result.required_count == 2 and result.alias_count == 2
    assert result.unavailable == (30,)
    assert "10.000" not in result.text and "20.000" not in result.text
    assert result == build_identifiers(
        gaia, bright, required={20, 10}, optional={30}, supplement={20}
    )


@pytest.mark.parametrize(
    "mutation",
    [
        "missing_required",
        "unapproved_fact",
        "unknown_fact",
        "bad_reference",
        "wrong_epoch",
        "faint_gaia",
    ],
)
def test_uncovered_or_unreviewed_default_star_associations_fail_closed(mutation: str) -> None:
    gaia, bright = observations()
    required, optional, supplement = {10, 20}, {30}, {20}
    if mutation == "missing_required":
        required.add(30)
    elif mutation == "unapproved_fact":
        supplement.clear()
    elif mutation == "unknown_fact":
        supplement.add(40)
    elif mutation == "bad_reference":
        required.add(99999)
    elif mutation == "wrong_epoch":
        gaia = [Star("gaia-dr3", "1", 10, 20, 2000, 0, 0, 5, "G")]
    else:
        gaia = [Star("gaia-dr3", "1", 10, 20, 2016, 0, 0, 9, "G")]
    with pytest.raises(ValueError):
        build_identifiers(gaia, bright, required=required, optional=optional, supplement=supplement)
