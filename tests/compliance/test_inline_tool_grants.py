# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_inline_tool_grants_supply_metadata_without_changing_sources_or_outputs() -> None:
    proof = json.loads((ROOT / "docs/provenance/inline-tool-grants.json").read_text())
    exceptions = json.loads((ROOT / ".reuse/known-exceptions.json").read_text())["files"]
    ledger = json.loads((ROOT / "docs/provenance/rights-review-ledger.json").read_text())
    retired = ledger["retired_source"]
    assert len(proof["files"]) == 9
    for row in proof["files"]:
        source = ROOT / row["path"]
        assert row["path"] not in exceptions
        if row["path"] in retired:
            assert retired[row["path"]] == row["sha256"]
            assert not source.exists() and not source.with_name(source.name + ".license").exists()
            continue
        assert hashlib.sha256(source.read_bytes()).hexdigest() == row["sha256"]
        text = source.read_text()
        assert row["copyright_notice"] in text
        metadata = source.with_name(source.name + ".license").read_text()
        assert "SPDX-License-Identifier: " + row["license"] in metadata
        if row["license"] == "MIT":
            assert "Permission is hereby granted" in text and "MIT License" in text
        else:
            assert row["license"] == "GPL-2.0-or-later"
            assert "either version 2" in text and "any later version" in text
    evidence = (ROOT / proof["evidence"]).read_bytes()
    assert hashlib.sha256(evidence).hexdigest() == proof["evidence_sha256"]
