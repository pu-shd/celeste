# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import hashlib
import json

import pytest

from tools.compliance.data_provenance import check
from tools.testing.leap_seconds import ROOT, ROWS, SOURCE

INSTALLED = "data/deltat/leap-seconds.list"


def test_leap_seconds_are_the_reviewed_iers_file() -> None:
    raw = SOURCE.read_bytes()
    assert b"This file is in the public domain." in raw
    assert b"#@\t4023129600\n" in raw  # 28 June 2027
    rows = ROWS.findall(raw)
    assert len(rows) == 28
    normalized = b"\n".join(b" ".join(row) for row in rows)
    assert hashlib.sha256(normalized).hexdigest() == (
        "2e482b6e78a4e972edf8ffc8d94ccc1c1f720dc399e720353dbcebefd68c70f3"
    )
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    row = next(row for row in manifest["files"] if row["path"] == INSTALLED)
    assert row["review"] == "approved"
    assert row["license"] == "LicenseRef-IERS-Leap-Seconds-Public-Domain"
    assert row["sha256"] == hashlib.sha256(raw).hexdigest()
    assert row["size"] == len(raw)


@pytest.mark.parametrize(
    "change",
    [
        {"path": "data/deltat/other.list"},
        {"origin": "https://example.test/unreviewed-mirror"},
        {"sha256": "0" * 64},
    ],
)
def test_leap_second_approval_is_specific_to_the_reviewed_source(change: dict[str, str]) -> None:
    rows = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    row = next(row for row in rows if row["path"] == INSTALLED) | change
    report = check(ROOT, {"schema_version": 1, "files": [row]}, {}, expected={row["path"]})
    assert f"unknown or unreviewed dataset rights: {row['path']}" in report["errors"]
