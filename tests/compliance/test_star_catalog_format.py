# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import configparser

import pytest

from tools.data_pipeline.free_stars import Star
from tools.data_pipeline.star_catalog_format import encode_catalog


def test_gaia_catalog_retains_identifiers_epoch_band_and_unknown_observation_flags() -> None:
    star = Star(
        "gaia-dr3",
        "1234567890123456789",
        359.999,
        -20.25,
        2016,
        None,
        None,
        7.9,
        "G",
        -0.25,
        8.0,
        None,
    )
    encoded = encode_catalog(
        [star], name="Gaia", title="Gaia DR3 G to8", input_name="stars.txt", output_name="gaia"
    )
    project = configparser.ConfigParser()
    project.read_string(encoded.project)
    assert project["Page2"]["epoch"] == "2016"
    assert project["Page3"]["label4"] == "mG"
    row = encoded.rows.splitlines()[0]

    def field(index: int) -> str:
        start = int(project["Page3"][f"fieldindex{index}"]) - 1
        size = int(project["Page3"][f"fieldlength{index}"])
        return row[start : start + size].strip()

    assert field(2) == star.identifier
    assert float(field(0)) == 359.999 and float(field(1)) == -20.25
    assert field(8) == field(9) == ""
    assert field(11) == "-0.250000000"
    assert "NO_PM" in field(12) and "NO_RP" in field(12)
    assert project["Page3"]["calcA8"] == "0.001"
    assert encoded.rows.isascii() and len(encoded.rows.splitlines()) == 1
    assert encoded == encode_catalog(
        [star], name="Gaia", title="Gaia DR3 G to8", input_name="stars.txt", output_name="gaia"
    )


def test_bright_supplement_preserves_its_distinct_epoch_v_band_and_names() -> None:
    star = Star("bsc5", "2491", 101.2871, -16.7161, 2000, -553, -1205, -1.46, "V", name="9Alp CMa")
    encoded = encode_catalog(
        [star],
        name="Brgt",
        title="BSC5 missing bright stars",
        input_name="bright.txt",
        output_name="bright",
    )
    project = configparser.ConfigParser()
    project.read_string(encoded.project)
    assert project["Page2"]["epoch"] == "2000"
    assert project["Page3"]["label3"] == "HR"
    assert project["Page3"]["label4"] == "mV"
    assert project["Page3"]["field5"] == project["Page3"]["field6"] == "0"
    assert "9Alp CMa" in encoded.rows and "NO_PM" not in encoded.rows


@pytest.mark.parametrize(
    "mutation", ["empty", "mixed", "duplicate", "epoch", "path", "newline", "overflow"]
)
def test_catalog_format_rejects_ambiguous_or_unrepresentable_inputs(mutation: str) -> None:
    stars = [Star("gaia-dr3", "1", 1, 2, 2016, 0, 0, 5, "G")]
    options = dict(name="Gaia", title="Gaia DR3", input_name="stars.txt", output_name="gaia")
    if mutation == "empty":
        stars = []
    elif mutation == "mixed":
        stars.append(Star("bsc5", "2", 1, 2, 2000, 0, 0, 5, "V"))
    elif mutation == "duplicate":
        stars *= 2
    elif mutation == "epoch":
        stars = [Star("gaia-dr3", "1", 1, 2, 2000, 0, 0, 5, "G")]
    elif mutation == "path":
        options["input_name"] = "../outside.txt"
    elif mutation == "newline":
        options["title"] = "injected\n[Page1]"
    else:
        stars = [Star("gaia-dr3", "1", 1, 2, 2016, 1e30, 0, 5, "G")]
    with pytest.raises(ValueError):
        encode_catalog(stars, **options)


def test_gaia_identifier_search_keys_fit_all_nineteen_digits() -> None:
    star = Star("gaia-dr3", "1234567890123456789", 1, 2, 2016, 0, 0, 5, "G")
    encoded = encode_catalog(
        [star],
        name="star",
        title="Gaia DR3 G to8",
        input_name="stars.txt",
        output_name="gaia-default",
    )
    project = configparser.ConfigParser()
    project.read_string(encoded.project)
    # Catgen derives primary search-key width from the stored ID field width.
    # Text19 preserves the complete source ID, while QWord8 truncates that key.
    assert project["Page2"]["identifierformat"] == "0"
    assert project["Page3"]["fieldlength2"] == "19"
    assert project["Page3"]["label3"] == "Gaia DR3"
    assert project["Page4"]["index"] == "1"
