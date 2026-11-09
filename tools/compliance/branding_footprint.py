# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Bound and report the branding delta from the accepted upstream merge."""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
from typing import Any

BASELINE_SHA256 = "32fa60938987c3c186d904bd0e726e0dc91362d6350ec15e0eed703413a36502"


def safe_path(root: Path, name: str) -> Path:
    relative = Path(name)
    if relative.is_absolute() or ".." in relative.parts or str(relative) != name:
        raise ValueError("unsafe branding inventory path")
    path = root / relative
    if path.is_symlink() or not path.resolve().is_relative_to(root.resolve()):
        raise ValueError("branding inventory contains an escaping path or symlink")
    return path


def identity(path: Path) -> dict[str, str] | None:
    if not path.exists():
        return None
    if not path.is_file():
        raise ValueError("branding inventory path is not a regular file")
    raw = path.read_bytes()
    digest = hashlib.sha1(
        b"blob " + str(len(raw)).encode() + b"\0" + raw, usedforsecurity=False
    ).hexdigest()
    return {"mode": "100755" if path.stat().st_mode & 0o100 else "100644", "git_blob_sha1": digest}


def compare(root: Path, baseline: dict[str, Any], allowed: dict[str, str]) -> dict[str, Any]:
    errors: list[str] = []
    changed: list[str] = []
    upstream: list[str] = []
    retired: list[str] = []
    files = baseline.get("files")
    frozen = baseline.get("frozen")
    if not isinstance(files, dict) or not files or not isinstance(frozen, dict) or not frozen:
        raise ValueError("missing or empty branding inventory")
    for name, record in sorted(files.items()):
        current = identity(safe_path(root, name))
        if current is None:
            retired.append(name)
        elif current != record["upstream"]:
            upstream.append(name)
        if current != record["prebrand"]:
            changed.append(name)
            if name not in allowed:
                errors.append("unallowlisted upstream branding edit: " + name)
            if name.endswith(".po"):
                errors.append("upstream translation must use an overlay: " + name)
    for name, reason in sorted(allowed.items()):
        safe_path(root, name)
        if name not in files or not isinstance(reason, str) or len(reason.strip()) < 10:
            errors.append("invalid upstream branding allowlist entry: " + name)
        if name not in changed:
            errors.append("stale upstream branding allowlist entry: " + name)
    for name, digest in sorted(frozen.items()):
        path = safe_path(root, name)
        if not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            errors.append("frozen modification notice evidence changed: " + name)
    return {
        "result": "fail" if errors else "pass",
        "upstream_tag": baseline.get("upstream_tag"),
        "upstream_commit": baseline.get("upstream_commit"),
        "prebrand_fork_commit": baseline.get("prebrand_fork_commit"),
        "rebrand_modified": changed,
        "upstream_modified": upstream,
        "retired": retired,
        "allowlist": allowed,
        "errors": errors,
    }


def check(root: Path) -> dict[str, Any]:
    raw = (root / "docs/provenance/branding-baseline.json").read_bytes()
    if hashlib.sha256(raw).hexdigest() != BASELINE_SHA256:
        raise ValueError("frozen prebrand inventory changed")
    allowed = json.loads((root / "config/branding-upstream-allowlist.json").read_text())
    if allowed.get("schema_version") != 1 or not isinstance(allowed.get("files"), dict):
        raise ValueError("missing or unparsed branding allowlist")
    return compare(root, json.loads(raw), allowed["files"])


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    args = parser.parse_args()
    try:
        result = check(args.root)
    except (OSError, ValueError, KeyError, TypeError) as error:
        result = {"result": "fail", "errors": [str(error)]}
    output = args.root / "build/branding-footprint.json"
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))
    return int(result["result"] != "pass")


if __name__ == "__main__":
    raise SystemExit(main())
