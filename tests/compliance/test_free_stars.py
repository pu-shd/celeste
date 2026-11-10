# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

import pytest

from tools.data_pipeline.free_stars import Star, find_matches, position_at_epoch, read_gaia_csv

HEADER = (
    "source_id,ra,dec,ref_epoch,pmra,pmdec,parallax,"
    "phot_g_mean_mag,phot_bp_mean_mag,phot_rp_mean_mag\n"
)


def star(
    identifier: str,
    ra: float,
    dec: float,
    epoch: float,
    pmra: float | None,
    pmdec: float | None,
    *,
    source: str = "gaia-dr3",
) -> Star:
    return Star(
        source, identifier, ra, dec, epoch, pmra, pmdec, 5.0, "G" if source == "gaia-dr3" else "V"
    )


def test_same_epoch_matching_handles_missing_gaia_proper_motion_without_false_gaps() -> None:
    # A BSC star moves20arcsec between2000and2016. Gaia has a position-only solution.
    bright = star("21", 10, 0, 2000, 1250, 0, source="bsc5")
    ra, dec = position_at_epoch(bright, 2016)
    gaia = star("123", ra, dec, 2016, None, None)
    matches = find_matches([gaia], [bright], radius_arcsec=1)
    assert len(matches["21"]) == 1 and matches["21"][0].source_id == "123"
    assert matches["21"][0].separation_arcsec < 1e-6


def test_matching_wraps_ra_and_handles_the_pole() -> None:
    gaia = [star("1", 359.9999, 0, 2016, None, None), star("2", 270, 89.99999, 2016, None, None)]
    bright = [
        star("10", 0.0001, 0, 2016, 0, 0, source="bsc5"),
        star("20", 90, 89.99999, 2016, 0, 0, source="bsc5"),
    ]
    matches = find_matches(gaia, bright, radius_arcsec=1)
    assert matches["10"][0].source_id == "1"
    assert matches["20"][0].source_id == "2"


def test_counterparts_are_sorted_without_assuming_the_nearest_star_has_the_right_identity() -> None:
    gaia = [star("1", 10.001, 0, 2016, None, None), star("2", 10, 0, 2016, None, None)]
    bright = [star("10", 10, 0, 2016, 0, 0, source="bsc5")]
    matches = find_matches(gaia, bright, radius_arcsec=30)
    assert [match.source_id for match in matches["10"]] == ["2", "1"]
    assert matches["10"][1].separation_arcsec == pytest.approx(3.6)
    assert find_matches(gaia, [star("20", 20, 0, 2016, 0, 0, source="bsc5")])["20"] == []


def test_native_gaia_epoch_and_missing_measurements_are_preserved(tmp_path: Path) -> None:
    path = tmp_path / "gaia.csv"
    path.write_text(HEADER + "123,12,34,2016,,,-0.2,7.9,,8.1\n")
    rows = read_gaia_csv(path)
    assert len(rows) == 1
    row = rows[0]
    assert row.identifier == "123" and row.epoch == 2016 and row.band == "G"
    assert row.pmra is None and row.pmdec is None
    assert row.parallax == -0.2 and row.bp is None and row.rp == 8.1


@pytest.mark.parametrize(
    "row",
    [
        "123,12,34,2016,nan,0,1,7,8,9",
        "123,12,91,2016,0,0,1,7,8,9",
        "123,360,34,2016,0,0,1,7,8,9",
        "123,12,34,2000,0,0,1,7,8,9",
        "123,12,34,2016,0,,1,7,8,9",
        "123,12,34,2016,0,0,1,8.01,8,9",
        "-1,12,34,2016,0,0,1,7,8,9",
        "123,12,34,2016,0,0,1,inf,8,9",
    ],
)
def test_wrong_query_or_invalid_gaia_observations_are_rejected(tmp_path: Path, row: str) -> None:
    path = tmp_path / "gaia.csv"
    path.write_text(HEADER + row + "\n")
    with pytest.raises(ValueError):
        read_gaia_csv(path)


def test_duplicate_gaia_identifiers_and_empty_results_are_rejected(tmp_path: Path) -> None:
    path = tmp_path / "gaia.csv"
    path.write_text(HEADER + "123,12,34,2016,0,0,1,7,8,9\n" * 2)
    with pytest.raises(ValueError):
        read_gaia_csv(path)
    path.write_text(HEADER)
    with pytest.raises(ValueError):
        read_gaia_csv(path)
