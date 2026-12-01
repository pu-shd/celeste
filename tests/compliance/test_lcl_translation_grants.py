# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import copy
import hashlib
import json
import shutil
from pathlib import Path

import pytest

from tools.compliance import data_provenance, scan_policy

ROOT = Path(__file__).resolve().parents[2]
PROOF = "data/lcl-translation-grants.json"
NAMES = {
    "ca",
    "cs",
    "de",
    "en",
    "es",
    "fi",
    "fr",
    "he",
    "id",
    "it",
    "lt",
    "nl",
    "no",
    "pl",
    "pt",
    "ru",
    "sk",
    "tr",
    "uk",
    "zh-cn",
    "zh_CN",
}
PATHS = {"data/language/lclstrconsts." + name + ".po" for name in NAMES}
PATHS.add("data/language/lclstrconsts.po")


def test_lcl_approvals_match_exact_historical_release_bytes_and_grants() -> None:
    from tools.compliance import lcl_grants

    document = json.loads((ROOT / PROOF).read_text())
    records = lcl_grants.load(ROOT, required=True)
    assert set(records) == PATHS
    assert len(records) == 22
    manifest = {
        row["path"]: row for row in json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    }
    pending = json.loads((ROOT / "data/known-pending.json").read_text())
    reuse_pending = json.loads((ROOT / ".reuse/known-exceptions.json").read_text())["files"]
    for name, record in records.items():
        row = manifest[name]
        assert row["review"] == "approved" and row["license"] == "LicenseRef-Lazarus-LCL-1.0.14"
        assert lcl_grants.matches(records, row)
        assert name not in pending and row["source_path"] not in reuse_pending
        assert (
            hashlib.sha256((ROOT / row["source_path"]).read_bytes()).hexdigest() == record["sha256"]
        )
        assert record["commit"] == "403d22e9e87bc374fb528672413608caead72759"
        assert record["url"].startswith(
            "https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/" + record["commit"] + "/"
        )
    for name, digest in document["evidence"].items():
        assert hashlib.sha256((ROOT / name).read_bytes()).hexdigest() == digest
    overview = (ROOT / "LICENSES/LicenseRef-Lazarus-LCL-1.0.14.txt").read_text()
    assert "+- lcl" in overview and "modified LGPL" in overview
    license_text = (ROOT / "LICENSES/LicenseRef-Lazarus-LCL-1.0.14.txt").read_text()
    assert "Version 2, June 1991" in license_text
    assert "LicenseRef-Lazarus-LCL-1.0.14" not in scan_policy.APPROVED
    assert "LicenseRef-Lazarus-LCL-1.0.14" not in data_provenance.DATA_LICENSES


@pytest.mark.parametrize("field", ["path", "source_path", "sha256", "license", "evidence_sha256"])
def test_lcl_grant_cannot_be_reused_for_other_files_or_licenses(field: str) -> None:
    from tools.compliance import lcl_grants

    records = lcl_grants.load(ROOT, required=True)
    row = next(
        row
        for row in json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
        if row["path"] in PATHS
    )
    changed = copy.deepcopy(row)
    changed[field] += "changed"
    assert not lcl_grants.matches(records, changed)


def test_lcl_grant_rejects_modified_supporting_evidence(tmp_path: Path) -> None:
    from tools.compliance import lcl_grants

    document = json.loads((ROOT / PROOF).read_text())
    for name in [PROOF, *document["evidence"]]:
        target = tmp_path / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, target)
    assert len(lcl_grants.load(tmp_path, required=True)) == 22
    for name in [PROOF, *document["evidence"]]:
        target = tmp_path / name
        original = target.read_bytes()
        target.write_bytes(original + b" ")
        with pytest.raises(ValueError, match="changed"):
            lcl_grants.load(tmp_path, required=True)
        target.write_bytes(original)


def test_unmatched_translation_files_remain_unapproved() -> None:
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    for row in manifest:
        if row["path"].startswith("data/language/lclstrconsts") and row["path"] not in PATHS:
            assert row["review"] == "pending" and row["license"] == "NOASSERTION"


def test_xplanet_license_document_has_verbatim_copy_permission() -> None:
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    row = next(row for row in manifest if row["path"] == "data/planet/COPYING")
    assert row["review"] == "approved"
    assert row["license"] == "LicenseRef-Verbatim-License-Text"
    evidence = (ROOT / row["evidence"]).read_text()
    assert "Everyone is permitted to copy and distribute verbatim copies" in evidence
    assert hashlib.sha256(evidence.encode()).hexdigest() == row["evidence_sha256"]
