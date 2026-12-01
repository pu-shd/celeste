# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_rights_ledger_covers_every_remaining_finding_without_approving_it() -> None:
    ledger = json.loads((ROOT / "docs/provenance/rights-review-ledger.json").read_text())
    assert ledger["release_approved"] is False
    sources = {
        "reuse": json.loads((ROOT / ".reuse/known-exceptions.json").read_text())["files"],
        "scancode": json.loads((ROOT / "config/scancode-known-exceptions.json").read_text())[
            "files"
        ],
        "installed_data": json.loads((ROOT / "data/known-pending.json").read_text()),
    }
    assert ledger["counts"] == {"reuse": 132, "scancode": 0, "installed_data": 11}
    for category, actual in sources.items():
        rows = ledger["pending"][category]
        assert len(rows) == len(actual)
        assert {row["path"] for row in rows} == set(actual)
        for row in rows:
            expected = actual[row["path"]]
            assert row["sha256"] == (expected if isinstance(expected, str) else expected["sha256"])
            assert row["status"] == "pending" and row["next_action"] and row["group"]
    assert sum(ledger["installed_data_groups"].values()) == 11
    assert not (
        set(ledger["retired_source"]) & (sources["reuse"].keys() | sources["scancode"].keys())
    )
    for path, digest in ledger["retired_source"].items():
        assert len(digest) == 64
        assert not (ROOT / path).exists()
    data = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    identity = {row["path"]: [row["sha256"], row["size"]] for row in data}
    assert len(identity) == ledger["installed_data_count"] == 1128
    replacements = ledger["installed_data_replacements"]
    assert len(replacements) == 34
    for path, replacement in replacements.items():
        assert path in ledger["resolved"]["installed_data"]
        after = replacement["after"]
        assert identity.pop(after.get("path", path)) == [after["sha256"], after["size"]]
        identity[path] = [replacement["before"]["sha256"], replacement["before"]["size"]]
    for path, retirement in ledger["installed_data_retirements"].items():
        assert path not in identity
        assert path in ledger["resolved"]["installed_data"]
        identity[path] = [retirement["sha256"], retirement["size"]]
    assert len(identity) == 1181
    assert (
        hashlib.sha256(json.dumps(identity, sort_keys=True).encode()).hexdigest()
        == (ledger["unchanged_installed_data_sha256"])
    )
