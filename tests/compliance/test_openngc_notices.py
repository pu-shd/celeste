# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_openngc_notice_and_sharealike_conversion_credits_ship_with_the_catalog() -> None:
    manifest = {
        r["path"]: r for r in json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    }
    listed = set((ROOT / "tools/cat.lst").read_text().splitlines())
    for folder in ("openngc", "DSoutlines"):
        notice = "cat/" + folder + "/NOTICE.txt"
        assert notice in listed
        text = (ROOT / "tools" / notice).read_text()
        assert all(
            term in text
            for term in [
                "Mattia Verga",
                "CC-BY-SA-4.0",
                "conversion",
                "https://creativecommons.org/licenses/by-sa/4.0/",
            ]
        )
        records = [row for path, row in manifest.items() if path.startswith("cat/" + folder + "/")]
        assert len(records) == (53 if folder == "openngc" else 6)
        assert all(
            row["review"] == "approved" and row["license"] == "CC-BY-SA-4.0" for row in records
        )
        assert notice in manifest


def test_existing_converted_catalog_bytes_are_unchanged() -> None:
    before = json.loads((ROOT / "data/openngc-before.json").read_text())["files"]
    assert len(before) == 57
    for row in before:
        path = ROOT / "tools" / row["path"]
        assert path.stat().st_size == row["size"]
        assert hashlib.sha256(path.read_bytes()).hexdigest() == row["sha256"]
