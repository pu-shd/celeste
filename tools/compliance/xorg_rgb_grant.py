# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Exact X.org grant for the one recorded xplanet color-name dataset."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
from typing import Any

MANIFEST = "data/xorg-rgb-grant.json"
MANIFEST_SHA256 = "b18cd026b77e563b79a7e7136a5761453cbe83a319201bb29cc389533ae4466b"
LICENSE = "LicenseRef-Xorg-RGB-1.1.0"


def load(root: Path, *, required: bool = False) -> dict[str, dict[str, str]]:
    path = root / MANIFEST
    if not path.exists() and not required:
        return {}
    if not path.is_file() or not path.resolve().is_relative_to(root.resolve()):
        raise ValueError("missing or unsafe X.org RGB grant inventory")
    raw = path.read_bytes()
    if hashlib.sha256(raw).hexdigest() != MANIFEST_SHA256:
        raise ValueError("reviewed X.org RGB grant inventory changed")
    document = json.loads(raw)
    for name, digest in document["evidence"].items():
        evidence = root / name
        if (
            not evidence.is_file()
            or not evidence.resolve().is_relative_to(root.resolve())
            or hashlib.sha256(evidence.read_bytes()).hexdigest() != digest
        ):
            raise ValueError("reviewed X.org RGB grant evidence changed")
    return {record["path"]: record for record in document["records"]}


def matches(records: dict[str, dict[str, str]], row: dict[str, Any]) -> bool:
    record = records.get(row.get("path", ""))
    return record is not None and all(
        row.get(key) == record[key]
        for key in ("path", "source_path", "sha256", "license", "evidence", "evidence_sha256")
    )
