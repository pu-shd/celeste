# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Exact historical LCL translation grants, restricted to recorded dataset bytes."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
from typing import Any

MANIFEST = "data/lcl-translation-grants.json"
MANIFEST_SHA256 = "bc916367e1d79518b22e94a39c04e552c4117208c96a770086b310f2c86e26e0"
LICENSE = "LicenseRef-Lazarus-LCL-1.0.14"


def load(root: Path, *, required: bool = False) -> dict[str, dict[str, str]]:
    source = root / MANIFEST
    if not source.exists() and not required:
        return {}
    if not source.is_file() or not source.resolve().is_relative_to(root.resolve()):
        raise ValueError("missing or unsafe LCL grant evidence")
    raw = source.read_bytes()
    if hashlib.sha256(raw).hexdigest() != MANIFEST_SHA256:
        raise ValueError("reviewed LCL grant inventory changed")
    document = json.loads(raw)
    for name, digest in document["evidence"].items():
        evidence = root / name
        if (
            not evidence.is_file()
            or not evidence.resolve().is_relative_to(root.resolve())
            or hashlib.sha256(evidence.read_bytes()).hexdigest() != digest
        ):
            raise ValueError("reviewed LCL supporting evidence changed")
    return {record["path"]: record for record in document["records"]}


def matches(records: dict[str, dict[str, str]], row: dict[str, Any]) -> bool:
    record = records.get(row.get("path", ""))
    return record is not None and all(
        row.get(key) == record[key]
        for key in (
            "path",
            "source_path",
            "sha256",
            "license",
            "origin",
            "evidence",
            "evidence_sha256",
        )
    )
