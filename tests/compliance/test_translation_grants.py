# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_only_explicit_same_package_translation_grants_are_approved() -> None:
    proof = json.loads((ROOT / "data/language-grants.json").read_text())
    assert len(proof["files"]) == 17
    manifest = {
        r["path"]: r for r in json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    }
    for row in proof["files"]:
        raw = (ROOT / row["source_path"]).read_bytes()
        assert hashlib.sha256(raw).hexdigest() == row["sha256"]
        header = raw.decode().split("msgid", 1)[0]
        assert "This file is distributed under the same license as the skychart package." in header
        assert hashlib.sha256(header.encode()).hexdigest() == row["header_sha256"]
        assert row["copyright"]
        assert manifest[row["path"]]["review"] == "approved"
        assert manifest[row["path"]]["license"] == "GPL-2.0-or-later"
    app = (ROOT / proof["application_notice_path"]).read_text()
    begin = app.index("{\nCopyright")
    notice = app[begin : app.index("}", begin) + 1]
    assert "any later version" in notice
    assert hashlib.sha256(notice.encode()).hexdigest() == proof["application_notice_sha256"]
