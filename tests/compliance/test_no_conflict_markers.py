# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""No tracked text file may keep a merge conflict marker.

A rebase of the spacecraft branch once left a diff3 marker ("||||||| parent
of ...") in docs/provenance/standalone-bundle.md. Markdown renders it as
text, so no other check noticed. The `=======` separator is left out: it is
also a setext heading underline.
"""

from __future__ import annotations

import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MARKER = re.compile(rb"^(<<<<<<< |\|\|\|\|\|\|\| |>>>>>>> )", re.MULTILINE)


# Not sources: tool state, virtual environments and build output. CI's
# container has the sources without a git checkout, so the tree is walked.
SKIPPED = {".git", ".venv", "build", "node_modules", "__pycache__", ".pytest_cache"}


def tracked_files() -> list[Path]:
    found: list[Path] = []
    for folder, names, files in os.walk(ROOT):
        names[:] = [name for name in names if name not in SKIPPED]
        found.extend(Path(folder) / name for name in files)
    return found


def test_no_tracked_file_keeps_a_conflict_marker() -> None:
    files = tracked_files()
    assert len(files) > 100, "the source tree was not found"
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
