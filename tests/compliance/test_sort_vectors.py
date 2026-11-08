# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_frozen_runtime_vectors_have_complete_verified_file_manifests() -> None:
    data = json.loads((ROOT / "tests/sort/recorded-vectors.json").read_text())
    assert data["schema_version"] == 1 and data["kind"] == "runtime-recorded-catgen-vectors"
    assert [row["fixture"] for row in data["fixtures"]] == [f"F{number}" for number in range(1, 6)]
    for fixture in data["fixtures"]:
        files = fixture["files"]
        names = {row["name"] for row in files}
        required = {"w5a.hdr", *(f"w5a{number:02d}.dat" for number in range(1, 51))}
        if fixture["fixture"] in {"F1", "F2", "F3"}:
            required.add("w5a.ixr")
        if fixture["fixture"] == "F5":
            required.add("reject.txt")
        assert names == required and len(files) == len(names)
        for row in files:
            assert len(row["sha256"]) == 64 and row["size"] >= 0
            if row["size"] <= 2048:
                raw = bytes.fromhex(row["hex"])
                assert len(raw) == row["size"] and hashlib.sha256(raw).hexdigest() == row["sha256"]
            else:
                assert fixture["fixture"] == "F4" and row["name"] == "w5a01.dat"
                assert row["size"] == 420000 and not row["hex"]
    assert data["fixtures"][0]["files"] == data["fixtures"][2]["files"], "file-list order is stable"


def test_large_vector_matches_the_independent_synthetic_record_pattern() -> None:
    data = json.loads((ROOT / "tests/sort/recorded-vectors.json").read_text())
    file = next(row for row in data["fixtures"][3]["files"] if row["name"] == "w5a01.dat")
    prefix = "00512502002a7515"
    a = bytes.fromhex(prefix + "4130303118fc")
    b = bytes.fromhex(prefix + "42303031dc05")
    c = bytes.fromhex(prefix + "43303031dc05")
    expected = a * 10000 + (b + c) * 10000
    assert len(expected) == 420000 and hashlib.sha256(expected).hexdigest() == file["sha256"]
