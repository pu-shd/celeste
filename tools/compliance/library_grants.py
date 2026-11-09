# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Pin original CALCEPH/HEALPix grants without editing source or baseline hashes."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

MANIFEST = "docs/provenance/library-license-elections.json"
MANIFEST_SHA256 = "903fc9fdbe0d750bef31a64fd17c9dbf320f90ebcc419e061b986b0ab1009951"


def load(root: Path, *, required: bool = False) -> dict[str, dict[str, str]]:
    source = root / MANIFEST
    if not source.exists() and not required:
        return {}
    if not source.is_file() or not source.resolve().is_relative_to(root.resolve()):
        raise ValueError("missing or unsafe library-grant inventory")
    raw = source.read_bytes()
    if hashlib.sha256(raw).hexdigest() != MANIFEST_SHA256:
        raise ValueError("reviewed library-grant inventory changed")
    document = json.loads(raw)
    for name, expected in document["evidence"].items():
        evidence = root / name
        if (
            not evidence.is_file()
            or not evidence.resolve().is_relative_to(root.resolve())
            or hashlib.sha256(evidence.read_bytes()).hexdigest() != expected
        ):
            raise ValueError("reviewed library-grant evidence changed")
    return {record["path"]: record for record in document["records"]}


def resolve(
    records: dict[str, dict[str, str]], path: str, content: bytes, expression: str | None
) -> dict[str, str] | None:
    record = records.get(path)
    digest = hashlib.sha256(content).hexdigest()
    if not record or digest != record["original_sha256"] or expression != record["scan_expression"]:
        return None
    return {
        "path": path,
        "sha256": digest,
        "raw_expression": record["scan_expression"],
        "effective_expression": record["effective_expression"],
        "authorization": "T13.4 explicit original CALCEPH/HEALPix grant",
        "provenance": MANIFEST,
    }
