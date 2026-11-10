# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Read only the explicitly selected BSC facts; never a complete catalog."""

from __future__ import annotations

import json
import re
from collections.abc import Set
from pathlib import Path
from typing import Any

from tools.data_pipeline.free_stars import Star

FIELDS = {
    "source",
    "identifier",
    "ra",
    "dec",
    "epoch",
    "pmra",
    "pmdec",
    "magnitude",
    "band",
    "parallax",
    "bp",
    "rp",
    "name",
    "variable",
}


def _unique(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    result: dict[str, Any] = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate selected-fact JSON key")
        result[key] = value
    return result


def read_selected_facts(path: Path, *, approved_ids: Set[int], source_sha256: str) -> list[Star]:
    if (
        path.is_symlink()
        or not path.is_file()
        or not 0 < path.stat().st_size <= 1000000
        or not 1 <= len(approved_ids) <= 70
        or any(type(hr) is not int or not 1 <= hr <= 9110 for hr in approved_ids)
        or re.fullmatch(r"[0-9a-f]{64}", source_sha256) is None
    ):
        raise ValueError("invalid limited bright-star input or approved identity set")
    doc = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=_unique)
    if (
        not isinstance(doc, dict)
        or set(doc) != {"schema_version", "source_input_sha256", "stars"}
        or type(doc["schema_version"]) is not int
        or doc["schema_version"] != 1
        or doc["source_input_sha256"] != source_sha256
        or not isinstance(doc["stars"], list)
        or len(doc["stars"]) != len(approved_ids)
    ):
        raise ValueError("unparsed or changed limited bright-star input")
    stars = []
    seen = set()
    for row in doc["stars"]:
        if not isinstance(row, dict) or set(row) != FIELDS:
            raise ValueError("unknown or missing selected-fact fields")
        for key in ("ra", "dec", "epoch", "magnitude"):
            if type(row[key]) not in {int, float}:
                raise ValueError("invalid selected-fact number")
        for key in ("pmra", "pmdec"):
            if row[key] is not None and type(row[key]) not in {int, float}:
                raise ValueError("invalid selected-fact proper motion")
        if (
            row["source"] != "bsc5"
            or row["epoch"] != 2000
            or row["band"] != "V"
            or row["magnitude"] > 6.5
            or any(row[key] is not None for key in ("parallax", "bp", "rp"))
        ):
            raise ValueError("selected facts must preserve the original source, epoch and V band")
        for key in ("identifier", "name", "variable"):
            if (
                not isinstance(row[key], str)
                or not row[key].isascii()
                or len(row[key]) > 128
                or any(ord(char) < 32 or ord(char) == 127 for char in row[key])
            ):
                raise ValueError("invalid selected-fact text")
        star = Star(**row)
        hr = int(star.identifier)
        if hr not in approved_ids or hr in seen:
            raise ValueError("unapproved or duplicate selected fact")
        seen.add(hr)
        stars.append(star)
    if seen != approved_ids:
        raise ValueError("selected facts omit an approved identifier")
    return sorted(stars, key=lambda star: int(star.identifier))
