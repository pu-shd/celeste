# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Recognize only exact license documents with express verbatim-copy permission."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

MANIFEST = "config/license-document-grants.json"
MANIFEST_SHA256 = "dfbba07c139c3fa2fa4133a0a38d973861d61c73e60ba235d135b8e997b1b3b6"


def load(root: Path, *, required: bool = False) -> dict[str, dict[str, str]]:
    manifest = root / MANIFEST
    if not manifest.exists() and not required:
        return {}
    if not manifest.is_file() or not manifest.resolve().is_relative_to(root.resolve()):
        raise ValueError("missing or unsafe license-document inventory")
    raw = manifest.read_bytes()
    if hashlib.sha256(raw).hexdigest() != MANIFEST_SHA256:
        raise ValueError("reviewed license-document inventory changed")
    document = json.loads(raw)
    for name, digest in document["evidence"].items():
        evidence = root / name
        if (
            not evidence.is_file()
            or not evidence.resolve().is_relative_to(root.resolve())
            or hashlib.sha256(evidence.read_bytes()).hexdigest() != digest
        ):
            raise ValueError("reviewed license-document evidence changed")
    return {record["path"]: record for record in document["records"]}


def resolve(
    records: dict[str, dict[str, str]], path: str, content: bytes, expression: str | None
) -> dict[str, str] | None:
    record = records.get(path)
    if (
        record is None
        or record["scan_expression"] != expression
        or hashlib.sha256(content).hexdigest() != record["sha256"]
        or record.get(
            "copy_notice", "Everyone is permitted to copy and distribute verbatim copies"
        ).encode()
        not in content
    ):
        return None
    return {
        "path": path,
        "sha256": record["sha256"],
        "raw_expression": record["scan_expression"],
        "effective_expression": "LicenseRef-Verbatim-License-Text",
        "kind": "license-document",
        "authorization": record.get(
            "authorization", "Exact original document's express copying permission"
        )
        + "; see "
        + MANIFEST,
    }
