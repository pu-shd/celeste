# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_every_bundled_toolbox_script_has_its_original_grant() -> None:
    reviewed = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    records = [row for row in reviewed if row["path"].startswith("data/script/")]
    evidence = json.loads((ROOT / "docs/provenance/original-toolbox-grants.json").read_text())
    original = {row["source_path"]: row for row in evidence["files"]}
    assert len(records) == 6
    assert set(original) == {row["source_path"] for row in records}
    for row in records:
        assert row["review"] == "approved", row["path"]
        assert row["license"] == "GPL-2.0-or-later"
        assert original[row["source_path"]]["sha256"] == row["sha256"]
        assert original[row["source_path"]]["source"].endswith(
            evidence["release_revision"] + "/" + row["source_path"]
        )
        assert hashlib.sha256((ROOT / row["source_path"]).read_bytes()).hexdigest() == row["sha256"]
