# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import base64
import struct
from pathlib import Path

import pytest

from tools.data_pipeline.bright_star_input import read_bsc_votable


def table(path: Path, *, hr: int = 21, null_pm: bool = False) -> Path:
    fields = (
        '<FIELD name="hr" datatype="short"/>'
        '<FIELD name="ra" datatype="double" unit="deg"/>'
        '<FIELD name="dec" datatype="double" unit="deg"/>'
        '<FIELD name="pmra" datatype="float" unit="arcsec/yr"/>'
        '<FIELD name="pmdec" datatype="float" unit="arcsec/yr"/>'
        '<FIELD name="vmag" datatype="float"/>'
        '<FIELD name="alt_name" datatype="char" arraysize="*"/>'
        '<FIELD name="var_id" datatype="char" arraysize="*"/>'
    )
    row = struct.pack(
        ">hddfff",
        hr,
        10,
        -20,
        float("nan") if null_pm else 0.125,
        float("nan") if null_pm else -0.25,
        3.5,
    )
    for text in (b"Example", b"V Example"):
        row += struct.pack(">i", len(text)) + text
    encoded = base64.b64encode(row).decode()
    path.write_text(
        '<VOTABLE xmlns="http://www.ivoa.net/xml/VOTable/v1.3"><RESOURCE>'
        '<INFO name="QUERY_STATUS" value="OK"/><TABLE>'
        + fields
        + '<DATA><BINARY><STREAM encoding="base64">'
        + encoded
        + "</STREAM></BINARY></DATA></TABLE></RESOURCE></VOTABLE>"
    )
    return path


def test_bsc_reader_preserves_published_units_names_and_unknown_motion(tmp_path: Path) -> None:
    result = read_bsc_votable(table(tmp_path / "input.xml"))
    assert result.input_rows == 1 and result.excluded_nonstellar == ()
    star = result.stars[0]
    assert (star.source, star.identifier, star.epoch, star.band) == ("bsc5", "21", 2000, "V")
    assert (star.ra, star.dec, star.pmra, star.pmdec, star.magnitude) == (10, -20, 125, -250, 3.5)
    assert (star.name, star.variable) == ("Example", "V Example")
    missing = read_bsc_votable(table(tmp_path / "unknown.xml", null_pm=True))
    assert missing.stars[0].pmra is None and missing.stars[0].pmdec is None


def test_documented_nonstellar_hr_objects_are_excluded_with_explicit_evidence(
    tmp_path: Path,
) -> None:
    path = table(tmp_path / "input.xml", hr=92)
    # Keep one stellar row, so an all-nonstellar result cannot count as success.
    text = path.read_text()
    other = table(tmp_path / "other.xml").read_text().split('encoding="base64">')[1].split("<")[0]
    first = text.split('encoding="base64">')[1].split("<")[0]
    encoded = base64.b64encode(base64.b64decode(first) + base64.b64decode(other)).decode()
    path.write_text(text.replace(first, encoded))
    result = read_bsc_votable(path)
    assert result.input_rows == 2 and result.excluded_nonstellar == (92,)
    assert [star.identifier for star in result.stars] == ["21"]
    with pytest.raises(ValueError, match="empty"):
        read_bsc_votable(table(tmp_path / "empty.xml", hr=92))


@pytest.mark.parametrize(
    "mutation",
    [
        "status",
        "missing_status",
        "duplicate",
        "unit",
        "datatype",
        "arraysize",
        "base64",
        "truncated",
        "external",
        "doctype",
        "empty",
    ],
)
def test_unparsed_incomplete_or_unsafe_bsc_input_fails_closed(
    tmp_path: Path, mutation: str
) -> None:
    path = table(tmp_path / "input.xml")
    text = path.read_text()
    if mutation == "status":
        text = text.replace('value="OK"', 'value="OVERFLOW"')
    elif mutation == "missing_status":
        text = text.replace('<INFO name="QUERY_STATUS" value="OK"/>', "")
    elif mutation == "duplicate":
        text = text.replace("<DATA>", '<FIELD name="hr" datatype="short"/><DATA>')
    elif mutation == "unit":
        text = text.replace('unit="deg"', 'unit="rad"')
    elif mutation == "datatype":
        text = text.replace('datatype="short"', 'datatype="boolean"')
    elif mutation == "arraysize":
        text = text.replace('arraysize="*"', 'arraysize="1000000000"')
    elif mutation == "base64":
        text = text.replace("</STREAM>", "!invalid!</STREAM>")
    elif mutation == "truncated":
        encoded = text.split('encoding="base64">')[1].split("<")[0]
        text = text.replace(encoded, base64.b64encode(base64.b64decode(encoded)[:-1]).decode())
    elif mutation == "external":
        text = text.replace(
            'encoding="base64"', 'encoding="base64" href="https://example.invalid/data"'
        )
    elif mutation == "doctype":
        text = '<!DOCTYPE VOTABLE [<!ENTITY x "expansion">]>' + text
    else:
        text = text.replace(text.split('encoding="base64">')[1].split("<")[0], "")
    path.write_text(text)
    with pytest.raises(ValueError):
        read_bsc_votable(path)
