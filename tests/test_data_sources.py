from __future__ import annotations

import json
from pathlib import Path


def test_sun_archive_is_a_pinned_prepared_input() -> None:
    root = Path(__file__).resolve().parents[1]
    lock = json.loads((root / "upstream.lock.json").read_text())
    entries = [entry for entry in lock["archives"] if entry["name"] == "spicesun"]
    assert len(entries) == 1
    assert entries[0]["url"] == (
        "https://downloads.sourceforge.net/project/skychart/4-source_data/data_spicesun.tgz"
    )
    assert entries[0]["sha256"] == (
        "6af3e926ef8be4d8cb76ad66b087f4724fb366fe282c6f3f79da4ab3a52c0418"
    )
    assert entries[0]["extract_to"] == "skychart/BaseData/data-spicesun"
    assert entries[0]["license"] == "NOASSERTION"
