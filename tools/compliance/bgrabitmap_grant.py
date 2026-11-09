# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Exact BGRABitmap11.6.6 author grant and preserved code-body inventory."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
from typing import Any

MANIFEST = "docs/provenance/bgrabitmap-grant.json"
MANIFEST_SHA256 = "90b689b04c240fe819adc57ffe11c90957f80dcdfa6ba6682fa3c1e613956650"
LICENSE = "LicenseRef-BGRABitmap-11.6.6-Modified-LGPL-3.0"


def load(root: Path, *, required: bool = False) -> dict[str, dict[str, Any]]:
    source = root / MANIFEST
    if not source.exists() and not required:
        return {}
    if not source.is_file() or not source.resolve().is_relative_to(root.resolve()):
        raise ValueError("missing or unsafe BGRABitmap grant")
    raw = source.read_bytes()
    if hashlib.sha256(raw).hexdigest() != MANIFEST_SHA256:
        raise ValueError("reviewed BGRABitmap grant inventory changed")
    document = json.loads(raw)
    for name, digest in document["evidence"].items():
        path = root / name
        if (
            not path.is_file()
            or not path.resolve().is_relative_to(root.resolve())
            or hashlib.sha256(path.read_bytes()).hexdigest() != digest
        ):
            raise ValueError("reviewed BGRABitmap grant evidence changed")
    return {row["path"]: row for row in document["records"]}


def resolve(
    records: dict[str, dict[str, Any]], path: str, content: bytes, expression: str | None
) -> dict[str, str] | None:
    record = records.get(path)
    digest = hashlib.sha256(content).hexdigest()
    if not record or digest != record["sha256"] or expression not in record["scan_expressions"]:
        return None
    return {
        "path": path,
        "sha256": digest,
        "raw_expression": expression or "",
        "effective_expression": str(record["effective_expression"]),
        "authorization": "T13.4 exact BGRABitmap11.6.6 published grant",
        "provenance": MANIFEST,
    }
