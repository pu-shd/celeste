# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import pytest

from tools.data_pipeline.free_stars import Star
from tools.data_pipeline.star_catalog_evidence import validate_native_records


def observation() -> Star:
    return Star(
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


def evidence() -> str:
    return (
        "STAR\tGaia DR3 1234567890123456789\t359.999000000000\t-20.250000000000"
        "\t7.900000\t0.000000000000\t0.000000000000\t-0.000250000012"
        "\t8.000000\t99.000000\tNO_PM NO_RP\n"
        "PASS: native free star records=1\n"
    )


def test_native_record_report_proves_values_and_unknown_flags() -> None:
    result = validate_native_records(evidence(), [observation()])
    assert result["result"] == "pass" and result["records"] == 1
    assert result["max_position_error_deg"] < 1e-9
    assert result["band"] == "G" and result["epoch"] == 2016


@pytest.mark.parametrize(
    "mutation",
    [
        "silent",
        "no_summary",
        "wrong_count",
        "duplicate",
        "wrong_id",
        "position",
        "magnitude",
        "motion",
        "parallax",
        "bp",
        "rp",
        "flag",
        "nan",
        "extra",
        "truncated",
        "mixed",
    ],
)
def test_native_record_report_fails_closed(mutation: str) -> None:
    text = evidence()
    stars = [observation()]
    if mutation == "silent":
        text = ""
    elif mutation == "no_summary":
        text = text.split("PASS:")[0]
    elif mutation == "wrong_count":
        text = text.replace("records=1", "records=2")
    elif mutation == "duplicate":
        text = text.splitlines()[0] + "\n" + text
    elif mutation == "wrong_id":
        text = text.replace("1234567890123456789", "1234567890123456788")
    elif mutation == "position":
        text = text.replace("359.999000000000", "359.990000000000")
    elif mutation == "magnitude":
        text = text.replace("7.900000", "7.910000")
    elif mutation == "motion":
        text = text.replace("\t0.000000000000", "\t1.000000000000", 1)
    elif mutation == "parallax":
        text = text.replace("-0.000250000012", "0.000250000012")
    elif mutation == "bp":
        text = text.replace("8.000000", "8.010000")
    elif mutation == "rp":
        text = text.replace("99.000000", "0.000000")
    elif mutation == "flag":
        text = text.replace("NO_PM", "")
    elif mutation == "nan":
        text = text.replace("359.999000000000", "nan")
    elif mutation == "extra":
        text += "unparsed output\n"
    elif mutation == "truncated":
        text = text.replace("\tNO_PM NO_RP", "")
    else:
        stars.append(Star("bsc5", "1", 1, 2, 2000, 0, 0, 5, "V"))
    with pytest.raises(ValueError):
        validate_native_records(text, stars)


def test_native_integer_milliarcsecond_positions_match_the_exact_format() -> None:
    star = Star(
        "gaia-dr3",
        "2769202742740232960",
        3.3089703843753013,
        15.183550741446307,
        2016,
        0.4915025684300727,
        -10.72983322504956,
        2.8534293,
        "G",
        6.947422027434692,
        3.1004689,
        3.0053737,
    )
    text = (
        "STAR\tGaia DR3 2769202742740232960\t3.308970277778\t15.183550833333"
        "\t2.853000\t0.000491502578\t-0.010729833506\t0.006947421934"
        "\t3.100000\t3.005000\t\nPASS: native free star records=1\n"
    )
    report = validate_native_records(text, [star])
    assert report["max_position_error_deg"] < 0.5 / 3600000
    assert report["max_encoded_position_error_deg"] < 1e-8
    with pytest.raises(ValueError):
        validate_native_records(text.replace("3.308970277778", "3.308970555556"), [star])


def test_native_verifier_supports_build_vm_python39_without_zip_keywords() -> None:
    from collections.abc import Iterable
    from typing import Any
    from unittest.mock import patch

    def legacy_zip(*values: Iterable[Any]) -> zip[Any]:
        return zip(*values, strict=False)

    with patch("tools.data_pipeline.star_catalog_evidence.zip", legacy_zip, create=True):
        result = validate_native_records(evidence(), [observation()])
    assert result["result"] == "pass" and result["records"] == 1
