# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_all_breeze_outputs_and_svg_sources_have_original_grants() -> None:
    proof = json.loads((ROOT / "data/themes.json").read_text())
    rows = proof["files"]
    actual = {
        p.relative_to(ROOT).as_posix() for p in (ROOT / "tools/data/Themes/default").rglob("*.png")
    }
    assert len(rows) == 816
    assert {r["path"] for r in rows} == actual
    assert len({r["svg"] for r in rows}) == 544
    grants = {
        line[2:].split(" (")[0]
        for line in (ROOT / "tools/data/Themes/src/COPYING").read_text().splitlines()
        if line.startswith("- ")
    }
    manifest = {
        r["source_path"]: r
        for r in json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    }
    pending = json.loads((ROOT / "data/known-pending.json").read_text())
    for row in rows:
        for field, expected in [("path", row["sha256"]), ("svg", row["svg_sha256"])]:
            assert hashlib.sha256((ROOT / row[field]).read_bytes()).hexdigest() == expected
        svg = Path(row["svg"])
        kde = svg.name in grants and not (
            svg.name == "view-mosaic.svg" and svg.parent.name == "16x16"
        )
        assert row["license"] == ("LGPL-3.0-or-later" if kde else "MIT")
        dataset = manifest[row["path"]]
        assert dataset["review"] == "approved" and dataset["license"] == row["license"]
        assert dataset["path"] not in pending
    for path, expected in proof["inputs"].items():
        assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == expected
    assert "816" in (ROOT / "NOTICES.txt").read_text()
    for name in ["arrow.bmp", "compass.bmp", "retic.cur"]:
        assert "data/Themes/default/" + name not in pending
        assert "tools/data/Themes/default/" + name not in manifest
    assert manifest["tools/data/Themes/default/starshape.bmp"]["review"] == "approved"
