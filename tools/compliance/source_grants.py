# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Exact, documented original grants; never an unknown-license exception."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

MANIFEST = "docs/provenance/source-license-elections.json"
MANIFEST_SHA256 = "4214a050933933913e78ea97292d66a3cf04c52d595ac7f45727459161e979d8"
MODIFICATION_NOTICE = b"{ Modified by catoastro contributors, 2026. }\n"


def load(root: Path, *, required: bool = False) -> dict[str, dict[str, str]]:
    source = root / MANIFEST
    if not source.exists() and not required:
        return {}
    if not source.is_file() or not source.resolve().is_relative_to(root.resolve()):
        raise ValueError("missing or unsafe source-grant evidence")
    raw = source.read_bytes()
    if hashlib.sha256(raw).hexdigest() != MANIFEST_SHA256:
        raise ValueError("reviewed source-grant inventory changed")
    document = json.loads(raw)
    for name, digest in document["evidence"].items():
        evidence = root / name
        if (
            not evidence.is_file()
            or not evidence.resolve().is_relative_to(root.resolve())
            or hashlib.sha256(evidence.read_bytes()).hexdigest() != digest
        ):
            raise ValueError("reviewed source-grant supporting evidence changed")
    return {record["path"]: record for record in document["records"]}


def resolve(
    records: dict[str, dict[str, str]], path: str, content: bytes, expression: str | None
) -> dict[str, str] | None:
    record = records.get(path)
    original = content.removeprefix(MODIFICATION_NOTICE)
    if (
        not record
        or record["scan_expression"] != expression
        or hashlib.sha256(original).hexdigest() != record["original_sha256"]
    ):
        return None
    return {
        "path": path,
        "sha256": hashlib.sha256(content).hexdigest(),
        "raw_expression": record["scan_expression"],
        "effective_expression": record["effective_expression"],
        "authorization": "T13.4 original explicit grant; see " + MANIFEST,
        "original_sha256": record["original_sha256"],
    }
