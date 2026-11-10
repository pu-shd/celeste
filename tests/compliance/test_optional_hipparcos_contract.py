# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_production_original_source_contract_matches_pinned_metadata() -> None:
    doc = json.loads((ROOT / "data/optional/hipparcos.json").read_text())
    source = (ROOT / "skychart/cu_hipparcos.pas").read_text()
    factory = source.split("function ProductionHipparcosSource: THipSourceSpec;", 2)[2].split(
        "\nend;", 1
    )[0]
    for field, key in [
        ("SourceBytes", "bytes"),
        ("SourceRows", "records"),
        ("SelectedRows", "selected_rows"),
        ("MissingPositionRows", "missing_position_rows"),
        ("MissingMagnitudeRows", "missing_vmag_rows"),
        ("SkippedRows", "skipped_rows"),
    ]:
        match = re.search(r"Result\." + field + r" := ([0-9]+);", factory)
        assert match and int(match[1]) == doc[key]
    assert "Result.URL := '" + doc["source_urls"][0] + "';" in factory
    assert "Result.SourceSHA256 := '" + doc["sha256"] + "';" in factory
    assert doc["records"] - doc["skipped_rows"] == doc["selected_rows"] == 117955
    assert doc["missing_vmag_within_missing_position"] is True
    assert doc["distributed_data"] is False and doc["terms"]["accept_before_download"] is True
