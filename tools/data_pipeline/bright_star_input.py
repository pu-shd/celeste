# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Read pinned HEASARC BSC5P factual observations for gap measurement only.

The complete input is never a distribution asset. Nonstellar HR objects are
listed explicitly by the primary HEASARC catalog provenance:
https://heasarc.gsfc.nasa.gov/W3Browse/all/bsc5p.html#provenance
"""

from __future__ import annotations

import base64
import binascii
import math
import struct
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from pathlib import Path

from tools.data_pipeline.free_stars import Star

NS = "{http://www.ivoa.net/xml/VOTable/v1.3}"
NONSTELLAR = frozenset(
    {92, 95, 182, 1057, 1841, 2472, 2496, 3515, 3671, 6309, 6515, 7189, 7539, 8296}
)
FORMATS = {"short": ">h", "int": ">i", "float": ">f", "double": ">d"}
REQUIRED = {"hr", "ra", "dec", "pmra", "pmdec", "vmag", "alt_name", "var_id"}
Value = str | int | float | None


@dataclass(frozen=True)
class BrightStarInput:
    stars: tuple[Star, ...]
    input_rows: int
    excluded_nonstellar: tuple[int, ...]


def _number(value: Value) -> float:
    if not isinstance(value, (int, float)) or not math.isfinite(value):
        raise ValueError("missing or invalid BSC numerical observation")
    return float(value)


def _optional_motion(value: Value) -> float | None:
    return None if value is None else _number(value) * 1000


def _text(value: Value) -> str:
    if (
        not isinstance(value, str)
        or len(value) > 128
        or any(ord(c) < 32 or ord(c) == 127 for c in value)
    ):
        raise ValueError("invalid BSC star name")
    return value.strip()


def read_bsc_votable(path: Path) -> BrightStarInput:
    if path.is_symlink() or not path.is_file() or not 0 < path.stat().st_size <= 8_000_000:
        raise ValueError("missing or oversized BSC input")
    raw = path.read_bytes()
    # This constrained input needs neither DTDs, comments nor entity declarations.
    if b"<!" in raw:
        raise ValueError("BSC input declarations are forbidden")
    try:
        root = ET.fromstring(raw)
    except ET.ParseError as error:
        raise ValueError("unparsed BSC VOTable") from error
    statuses = root.findall(f".//{NS}INFO[@name='QUERY_STATUS']")
    tables = root.findall(f".//{NS}TABLE")
    if not statuses or any(item.get("value") != "OK" for item in statuses) or len(tables) != 1:
        raise ValueError("BSC query is missing, incomplete or unsuccessful")
    table = tables[0]
    fields = table.findall(f"{NS}FIELD")
    names = [field.get("name", "") for field in fields]
    if not names or len(names) > 100 or len(set(names)) != len(names) or not REQUIRED <= set(names):
        raise ValueError("missing or duplicate BSC query fields")
    for field in fields:
        name, datatype = field.get("name"), field.get("datatype")
        if datatype == "char":
            valid = field.get("arraysize") == "*"
        else:
            valid = datatype in FORMATS and field.get("arraysize") is None
        if not valid:
            raise ValueError("unsupported BSC field encoding")
        expected_unit = {"ra": "deg", "dec": "deg", "pmra": "arcsec/yr", "pmdec": "arcsec/yr"}.get(
            name or ""
        )
        if expected_unit is not None and field.get("unit") != expected_unit:
            raise ValueError("BSC observation units differ from the published contract")
    streams = table.findall(f"{NS}DATA/{NS}BINARY/{NS}STREAM")
    if len(streams) != 1 or streams[0].attrib != {"encoding": "base64"}:
        raise ValueError("missing, external or unsupported BSC binary stream")
    try:
        binary = base64.b64decode("".join((streams[0].text or "").split()), validate=True)
    except (ValueError, binascii.Error) as error:
        raise ValueError("invalid BSC base64 stream") from error
    position = 0
    rows = 0
    stars = []
    excluded = []
    seen = set()
    try:
        while position < len(binary):
            values: dict[str, Value] = {}
            for name, field in zip(names, fields, strict=True):
                datatype = field.get("datatype", "")
                if datatype == "char":
                    size = struct.unpack_from(">i", binary, position)[0]
                    position += 4
                    if not 0 <= size <= 10000 or position + size > len(binary):
                        raise ValueError("invalid BSC string length")
                    value: Value = binary[position : position + size].decode("utf-8")
                    position += size
                else:
                    fmt = FORMATS[datatype]
                    value = struct.unpack_from(fmt, binary, position)[0]
                    position += struct.calcsize(fmt)
                    null = field.find(f"{NS}VALUES")
                    if (null is not None and str(value) == null.get("null")) or (
                        isinstance(value, float) and math.isnan(value)
                    ):
                        value = None
                    elif isinstance(value, float) and not math.isfinite(value):
                        raise ValueError("non-finite BSC observation")
                values[name] = value
            hr = values["hr"]
            if type(hr) is not int or not 1 <= hr <= 9110 or hr in seen:
                raise ValueError("invalid or duplicate BSC identifier")
            seen.add(hr)
            rows += 1
            if rows > 10000:
                raise ValueError("BSC input exceeds the published catalog size")
            if hr in NONSTELLAR:
                excluded.append(hr)
                continue
            star = Star(
                "bsc5",
                str(hr),
                _number(values["ra"]),
                _number(values["dec"]),
                2000,
                _optional_motion(values["pmra"]),
                _optional_motion(values["pmdec"]),
                _number(values["vmag"]),
                "V",
                name=_text(values["alt_name"]),
                variable=_text(values["var_id"]),
            )
            if star.magnitude > 6.5:
                raise ValueError("BSC observation is outside the naked-eye selection")
            stars.append(star)
    except (struct.error, UnicodeError) as error:
        raise ValueError("truncated or unparsed BSC binary row") from error
    if not stars:
        raise ValueError("empty stellar BSC result cannot establish completeness")
    return BrightStarInput(tuple(stars), rows, tuple(sorted(excluded)))
