# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Reject retired license-review material anywhere in reachable Git history."""

from __future__ import annotations

import json
import subprocess
from pathlib import Path

INVENTORY = "docs/provenance/public-history-inventory.json"


def history_conflicts(root: Path, retired_paths: set[str], retired_blobs: set[str]) -> list[str]:
    def git(*args: str) -> bytes:
        return subprocess.check_output(["git", "-C", str(root), *args])

    objects = git("rev-list", "--objects", "--no-object-names", "--all", "HEAD").splitlines()
    paths = git(
        "log", "--all", "HEAD", "-m", "--no-renames", "--format=", "--name-only", "-z"
    ).split(b"\0")
    return [
        *(
            f"retired path: {path}"
            for path in sorted(
                retired_paths.intersection(
                    path.decode("utf-8", "surrogateescape") for path in paths
                )
            )
        ),
        *(
            f"retired Git blob: {oid}"
            for oid in sorted(retired_blobs.intersection(oid.decode("ascii") for oid in objects))
        ),
    ]


def main() -> int:
    root = Path(__file__).resolve().parents[2]
    inventory = json.loads((root / INVENTORY).read_text())
    paths = set(inventory["removed_paths"])
    blobs = set(inventory["removed_blobs"])
    if not paths or not blobs:
        raise ValueError("retired history inventory is empty")
    conflicts = history_conflicts(root, paths, blobs)
    if conflicts:
        print("\n".join(conflicts))
        return 1
    print(f"Git history excludes {len(paths)} retired paths and {len(blobs)} retired blobs")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
