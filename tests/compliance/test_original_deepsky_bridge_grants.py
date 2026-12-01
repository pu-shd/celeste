# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_bridge_templates_match_the_reviewed_application_release() -> None:
    filenames = {"d2k.hdr", "d2k.info2", "d2k.prj", "ds2000.cdc3"}
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    records = {row["path"]: row for row in manifest["files"]}
    for name in sorted(filenames):
        row = records["data/sample/" + name]
        assert row["review"] == "approved", name
        assert row["license"] == "GPL-2.0-or-later"
        assert hashlib.sha256((ROOT / row["source_path"]).read_bytes()).hexdigest() == row["sha256"]
    project = (ROOT / "tools/data/sample/d2k.prj").read_text(encoding="latin-1")
    assert "inputfiles0=ds2000.dat" in project
    assert "ds2000.dat" not in {Path(row["path"]).name for row in records.values()}
