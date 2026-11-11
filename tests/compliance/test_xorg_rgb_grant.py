# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
import shutil
from collections import Counter
from pathlib import Path

import pytest

from tools.compliance import data_provenance, scan_policy

ROOT = Path(__file__).resolve().parents[2]


def test_xplanet_rgb_is_an_unchanged_subset_of_the_licensed_xorg_table() -> None:
    from tools.compliance import xorg_rgb_grant

    proof = json.loads((ROOT / xorg_rgb_grant.MANIFEST).read_text())
    records = xorg_rgb_grant.load(ROOT, required=True)
    assert set(records) == {"data/planet/rgb.txt"}
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    row = next(row for row in manifest if row["path"] == "data/planet/rgb.txt")
    assert row["review"] == "approved" and xorg_rgb_grant.matches(records, row)
    original = ROOT / "docs/provenance/evidence/xplanet-r224-rgb.txt"
    primary = ROOT / "data/sources/xorg-rgb-1.1.0.txt"
    assert hashlib.sha256(original.read_bytes()).hexdigest() == row["sha256"]
    for name, digest in proof["evidence"].items():
        assert hashlib.sha256((ROOT / name).read_bytes()).hexdigest() == digest
    old = [
        tuple(line.split())
        for line in original.read_text().splitlines()
        if line and not line.startswith(("#", "!"))
    ]
    new = [
        tuple(line.split())
        for line in primary.read_text().splitlines()
        if line and not line.startswith(("#", "!"))
    ]
    assert len(old) == 752 and len(new) == 782
    assert not (Counter(old) - Counter(new))
    for record in old:
        assert len(record) >= 4 and all(0 <= int(value) <= 255 for value in record[:3])
    license_text = (ROOT / "LICENSES/LicenseRef-Xorg-RGB-1.1.0.txt").read_text()
    assert "Permission to use, copy, modify, distribute, and sell" in license_text
    assert "The Open Group" in license_text
    assert xorg_rgb_grant.LICENSE not in data_provenance.DATA_LICENSES
    assert xorg_rgb_grant.LICENSE not in scan_policy.APPROVED


@pytest.mark.parametrize("field", ["path", "source_path", "sha256", "license"])
def test_xorg_data_grant_is_restricted_to_the_reviewed_dataset(field: str) -> None:
    from tools.compliance import xorg_rgb_grant

    records = xorg_rgb_grant.load(ROOT, required=True)
    row = next(
        row
        for row in json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
        if row["path"] == "data/planet/rgb.txt"
    )
    assert xorg_rgb_grant.matches(records, row)
    assert not xorg_rgb_grant.matches(records, row | {field: row[field] + "changed"})


def test_xorg_grant_rejects_changed_inventory_and_source_evidence(tmp_path: Path) -> None:
    from tools.compliance import xorg_rgb_grant

    document = json.loads((ROOT / xorg_rgb_grant.MANIFEST).read_text())
    for name in [xorg_rgb_grant.MANIFEST, *document["evidence"]]:
        target = tmp_path / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, target)
    assert len(xorg_rgb_grant.load(tmp_path, required=True)) == 1
    for name in [xorg_rgb_grant.MANIFEST, *document["evidence"]]:
        target = tmp_path / name
        raw = target.read_bytes()
        target.write_bytes(raw + b" ")
        with pytest.raises(ValueError, match="changed"):
            xorg_rgb_grant.load(tmp_path, required=True)
        target.write_bytes(raw)
