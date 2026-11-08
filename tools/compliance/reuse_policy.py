# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Allow only explicitly recorded, unchanged pre-existing REUSE exceptions.

A baseline exception is a remediation task, not a license grant or release
approval. New, changed, missing or unparsed evidence always fails.
"""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
from typing import Any

_METADATA = {"missing_copyright_info", "missing_licensing_info"}
_GLOBAL = {
    "bad_licenses",
    "deprecated_licenses",
    "licenses_without_extension",
    "missing_licenses",
    "unused_licenses",
    "read_errors",
}


def check(
    root: Path,
    report: dict[str, Any],
    allowed: dict[str, Any],
    *,
    baseline: dict[str, Any] | None = None,
) -> dict[str, Any]:
    errors: list[str] = []
    tolerated: set[str] = set()
    files = report.get("files")
    problems = report.get("non_compliant")
    summary = report.get("summary")
    if report.get("lint_version") != "1.0":
        errors.append("missing or unsupported REUSE report version")
    if not isinstance(files, list) or not files:
        errors.append("missing or empty REUSE file inventory")
        files = []
    if not isinstance(summary, dict) or summary.get("files_total") != len(files):
        errors.append("REUSE file count is missing or inconsistent")
    if not isinstance(problems, dict):
        errors.append("missing or unparsed REUSE non_compliant results")
        problems = {}
    for category, paths in problems.items():
        if category not in _METADATA | _GLOBAL or not isinstance(paths, list):
            errors.append(f"unknown or unparsed REUSE failure category: {category}")
            continue
        if category in _GLOBAL:
            if paths:
                errors.append(f"global REUSE failure: {category}")
            continue
        for path in paths:
            if not isinstance(path, str) or path not in allowed:
                errors.append(f"new REUSE metadata failure: {path}")
            else:
                tolerated.add(path)
    if baseline is not None:
        for path, record in allowed.items():
            if path not in baseline:
                errors.append(f"new exception cannot be added: {path}")
            elif not isinstance(record, dict) or record.get("sha256") != baseline[path].get(
                "sha256"
            ):
                errors.append(f"baseline exception hash cannot be changed: {path}")
    for path, record in allowed.items():
        relative = Path(path)
        if relative.is_absolute() or ".." in relative.parts or not path:
            errors.append("unsafe exception path")
            continue
        file = root / relative
        if not file.is_file() or not file.resolve().is_relative_to(root.resolve()):
            errors.append(f"exception file missing or unsafe: {path}")
            continue
        if not isinstance(record, dict) or not all(
            isinstance(record.get(k), str) and record[k] for k in ("sha256", "issue", "reason")
        ):
            errors.append(f"incomplete exception record: {path}")
            continue
        if hashlib.sha256(file.read_bytes()).hexdigest() != record["sha256"]:
            errors.append(f"exception changed without resolving licensing: {path}")
        if path not in tolerated:
            errors.append(f"stale exception must be removed: {path}")
    seen: set[str] = set()
    for row in files:
        if not isinstance(row, dict) or not isinstance(row.get("path"), str):
            errors.append("unparsed REUSE file entry")
            continue
        path = row["path"]
        if path in seen:
            errors.append(f"duplicate REUSE file entry: {path}")
        seen.add(path)
        copyrights, expressions = row.get("copyrights"), row.get("spdx_expressions")
        if not isinstance(copyrights, list) or not isinstance(expressions, list):
            errors.append(f"unparsed REUSE file metadata: {path}")
        elif (not copyrights or not expressions) and path not in tolerated:
            errors.append(f"file metadata missing from failure inventory: {path}")
    state = "fail" if errors else ("pass-with-known-exceptions" if tolerated else "pass")
    return {
        "result": state,
        "release_approved": state == "pass",
        "files": len(files),
        "exceptions": sorted(tolerated),
        "errors": errors,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--exceptions", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--baseline", type=Path)
    args = parser.parse_args()
    report = json.loads(args.report.read_text())
    allowed = json.loads(args.exceptions.read_text())["files"]
    baseline = json.loads(args.baseline.read_text())["files"] if args.baseline else None
    result = check(args.root, report, allowed, baseline=baseline)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    print(
        json.dumps(
            {
                "result": result["result"],
                "files": result["files"],
                "known_exceptions": len(result["exceptions"]),
                "errors": result["errors"],
                "release_approved": result["release_approved"],
            },
            indent=2,
        )
    )
    return 1 if result["errors"] else 0


if __name__ == "__main__":
    raise SystemExit(main())
