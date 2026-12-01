# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Convert a pinned GeoNames snapshot to the three existing location sample formats."""

from __future__ import annotations

import hashlib
import json
import re
from decimal import Decimal
from pathlib import Path
from zipfile import ZipFile

SNAPSHOT = "data/sources/geonames"
OUTPUT = "tools/data/sample"
CODE = re.compile(r"[A-Z]{2}")


def fields(text: str) -> list[list[str]]:
    return [line.split("\t") for line in text.splitlines() if line and not line.startswith("#")]


def label(value: str) -> str:
    value = value.strip()
    if not value or any(ord(char) < 32 for char in value):
        raise ValueError("invalid location name")
    # The existing importer accepts SQLite-escaped double quotes in text columns.
    return value.replace('"', '""')


def position(value: str, maximum: int) -> str:
    number = Decimal(value)
    if not number.is_finite() or abs(number) > maximum:
        raise ValueError("out-of-range geographic coordinate")
    return format(number, "f")


def tsv(rows: list[list[str]]) -> str:
    return "".join("\t".join(row) + "\n" for row in rows)


def build(root: Path) -> dict[str, str]:
    source = root / SNAPSHOT
    manifest = json.loads((source / "snapshot.json").read_text())
    for name in ("countryInfo.txt", "admin1CodesASCII.txt", "cities15000.zip"):
        data = (source / name).read_bytes()
        if hashlib.sha256(data).hexdigest() != manifest["files"][name]["sha256"]:
            raise ValueError(f"GeoNames source hash differs: {name}")

    countries: dict[str, str] = {}
    country_rows = []
    for row in fields((source / "countryInfo.txt").read_text()):
        iso, code = row[0], row[3] or row[0]
        if not CODE.fullmatch(iso) or not CODE.fullmatch(code) or iso in countries:
            raise ValueError("invalid GeoNames country code")
        countries[iso] = code
        country_rows.append([code, iso, label(row[4])])
    states = {}
    for row in fields((source / "admin1CodesASCII.txt").read_text()):
        if row[0].startswith("US."):
            state = row[0][3:]
            if not CODE.fullmatch(state) or state in states:
                raise ValueError("invalid GeoNames US state code")
            states[state] = label(row[1])
    country_rows.extend(
        ["US-" + code, "US", "United States - " + name] for code, name in states.items()
    )
    if len({row[0] for row in country_rows}) != len(country_rows):
        raise ValueError("duplicate country key")

    world, us = [], []
    ids = set()
    with ZipFile(source / "cities15000.zip") as archive:
        city_rows = fields(archive.read("cities15000.txt").decode("utf-8"))
    for row in city_rows:
        if len(row) != 19 or row[6] != "P" or not re.fullmatch(r"[A-Z0-9]+", row[7]):
            raise ValueError("unexpected GeoNames populated-place record")
        locid = int(row[0])
        if not 0 < locid < 99999999 or locid in ids:
            raise ValueError("invalid or duplicate location identifier")
        ids.add(locid)
        name, iso = label(row[1]), row[8]
        latitude, longitude = position(row[4], 90), position(row[5], 180)
        if iso == "US":
            state = row[10]
            if state not in states:
                raise ValueError(f"unrecognized US state code: {state}")
            values = [""] * 16
            values[0], values[1], values[2], values[3], values[5] = (
                str(locid),
                name,
                "Populated Place",
                state,
                name,
            )
            values[9], values[10], values[15] = latitude, longitude, str(int(row[15] or row[16]))
            us.append(values)
        else:
            values = [""] * 23
            values[0], values[2], values[3], values[4] = "1", str(locid), latitude, longitude
            values[9], values[10], values[12], values[22] = "P", row[7], countries[iso], name
            world.append(values)
    return {"country.dat": tsv(sorted(country_rows)), "world.dat": tsv(world), "us.dat": tsv(us)}


if __name__ == "__main__":
    root = Path.cwd()
    for file, data in build(root).items():
        (root / OUTPUT / file).write_text(data)
