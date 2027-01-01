# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""No tracked text file may keep a merge conflict marker.

A rebase of the spacecraft branch once left a diff3 marker ("||||||| parent
of ...") in docs/provenance/standalone-bundle.md. Markdown renders it as
text, so no other check noticed. The `=======` separator is left out: it is
also a setext heading underline.
"""

from __future__ import annotations

import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MARKER = re.compile(rb"^(<<<<<<< |\|\|\|\|\|\|\| |>>>>>>> )", re.MULTILINE)


def tracked_files() -> list[Path]:
    listing = subprocess.run(
        ["git", "ls-files", "-z"], cwd=ROOT, check=True, capture_output=True
    ).stdout
    return [ROOT / name.decode() for name in listing.split(b"\0") if name]


def test_no_tracked_file_keeps_a_conflict_marker() -> None:
    files = tracked_files()
    assert files, "git ls-files listed no files"
    marked = []
    for path in files:
        if not path.is_file():
            continue
        data = path.read_bytes()
        if b"\0" in data[:8192]:
            continue
        if MARKER.search(data):
            marked.append(str(path.relative_to(ROOT)))
    assert marked == []
