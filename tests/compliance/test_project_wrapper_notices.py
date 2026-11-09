# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_project_wrapper_notices_preserve_every_original_byte() -> None:
    record = json.loads((ROOT / "docs/provenance/project-wrappers.json").read_text())
    assert record["license"] == "GPL-2.0-or-later"
    assert record["grant_url"].endswith("/documentation/software_license")
    assert len(record["files"]) == 2
    for row in record["files"]:
        raw = (ROOT / row["path"]).read_bytes()
        assert b"SPDX-License-Identifier: GPL-2.0-or-later" in raw
        assert b"Modified by catoastro contributors, 2026" in raw
        body = raw.split(b"CATOASTRO PROJECT NOTICE END", 1)[1]
        body = body.removeprefix(b" */\n").removeprefix(b" }\n")
        assert hashlib.sha256(body).hexdigest() == row["original_sha256"]
