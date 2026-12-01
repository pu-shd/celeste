# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_original_build_files_keep_their_verified_grant() -> None:
    evidence = json.loads((ROOT / "docs/provenance/original-build-file-grants.json").read_text())
    pending = json.loads((ROOT / ".reuse/known-exceptions.json").read_text())["files"]
    assert len(evidence["files"]) == 32
    for row in evidence["files"]:
        path = ROOT / row["path"]
        assert hashlib.sha256(path.read_bytes()).hexdigest() == row.get(
            "current_sha256", row["sha256"]
        )
        assert row["path"] not in pending
        assert path.with_name(path.name + ".license").read_text().splitlines() == [
            f"SPDX-FileCopyrightText: {row['copyright']}",
            f"SPDX-License-Identifier: {evidence['license']}",
        ]
