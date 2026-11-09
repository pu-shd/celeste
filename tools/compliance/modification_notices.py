# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Require dated notices for every changed file from the original imported tree."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path
from typing import Any

NOTICE = b"Modified by catoastro contributors, 2026"
BASELINE_SHA256 = "6aada828493f0aa073d94e252b0c24e38c10e77caeb68b18e9fa3fa6d5179146"


def check(root: Path, baseline: Path) -> dict[str, Any]:
    raw = baseline.read_bytes()
    if (
        baseline.name == "modification-baseline.json"
        and hashlib.sha256(raw).hexdigest() != BASELINE_SHA256
    ):
        raise ValueError("original modification baseline changed")
    document = json.loads(raw)
    if document.get("schema_version") != 1 or not re.fullmatch(
        r"[a-f0-9]{40}", document.get("original_commit", "")
    ):
        raise ValueError("invalid modification baseline")
    errors: list[str] = []
    modified: list[str] = []
    retired: list[str] = []
    changes = root / "CHANGES.md"
    if not changes.is_file() or not changes.resolve().is_relative_to(root.resolve()):
        errors.append("missing or unsafe CHANGES.md")
    elif (
        NOTICE not in changes.read_bytes() or document["original_commit"] not in changes.read_text()
    ):
        errors.append("CHANGES.md lacks dated notice or original baseline")
    files = document.get("files")
    if not isinstance(files, dict) or not files:
        raise ValueError("empty modification baseline")
    for name, record in sorted(files.items()):
        relative = Path(name)
        if relative.is_absolute() or ".." in relative.parts or not relative.parts:
            raise ValueError("unsafe modification baseline path")
        path = root / relative
        if not path.exists():
            retired.append(name)
            continue
        if not path.is_file() or not path.resolve().is_relative_to(root.resolve()):
            errors.append("unsafe modified source: " + name)
            continue
        content = path.read_bytes()
        digest = hashlib.sha1(
            b"blob " + str(len(content)).encode() + b"\0" + content, usedforsecurity=False
        ).hexdigest()
        if digest == record["git_blob_sha1"]:
            continue
        modified.append(name)
        if NOTICE in content:
            continue
        companion = path.with_name(path.name + ".license")
        if companion.is_file() and companion.resolve().is_relative_to(root.resolve()):
            metadata = companion.read_bytes()
            if (
                NOTICE in metadata
                and b"SPDX-License-Identifier:" in metadata
                and b"SPDX-FileCopyrightText:" in metadata
            ):
                continue
        errors.append("modified file lacks dated notice: " + name)
    return {
        "result": "fail" if errors else "pass",
        "modified": modified,
        "retired": retired,
        "errors": errors,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    args = parser.parse_args()
    result = check(args.root, args.root / "docs/provenance/modification-baseline.json")
    print(json.dumps(result, indent=2))
    return int(result["result"] != "pass")


if __name__ == "__main__":
    raise SystemExit(main())
