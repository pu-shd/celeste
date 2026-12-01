# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
import shutil
from pathlib import Path

import pytest

from tools.compliance import scan_policy

ROOT = Path(__file__).resolve().parents[2]
MAL = "skychart/component/libsql/ModifiedArtisticLicense.txt"
PATHS = {
    MAL,
    "skychart/gpl.txt",
    "skychart/library/catalog/gpl.txt",
    "skychart/library/wcs/COPYING",
}


def test_verbatim_license_documents_are_distinguished_from_program_grants() -> None:
    from tools.compliance import license_documents

    records = license_documents.load(ROOT, required=True)
    assert set(records) == PATHS
    exceptions = json.loads((ROOT / "config/scancode-known-exceptions.json").read_text())["files"]
    assert PATHS.isdisjoint(exceptions)
    rows = []
    for name, record in records.items():
        content = (ROOT / name).read_bytes()
        if name == MAL:
            assert b"1. You may make and give away copies" in content
        else:
            assert b"Everyone is permitted to copy and distribute verbatim copies" in content
        assert license_documents.resolve(records, name, content, record["scan_expression"])
        assert (
            license_documents.resolve(records, name, content + b" ", record["scan_expression"])
            is None
        )
        assert (
            license_documents.resolve(records, name + ".c", content, record["scan_expression"])
            is None
        )
        assert license_documents.resolve(records, name, content, "MIT") is None
        rows.append(
            {
                "type": "file",
                "path": name,
                "sha256": hashlib.sha256(content).hexdigest(),
                "scan_errors": [],
                "detected_license_expression_spdx": record["scan_expression"],
            }
        )
    own = "skychart/cu_branding.pas"
    rows.append(
        {
            "type": "file",
            "path": own,
            "sha256": hashlib.sha256((ROOT / own).read_bytes()).hexdigest(),
            "scan_errors": [],
            "detected_license_expression_spdx": "GPL-3.0-or-later",
        }
    )
    report = {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": rows,
    }
    result = scan_policy.check(ROOT, report, {}, expected=PATHS | {own})
    assert result["result"] == "pass", result
    assert {row["path"] for row in result["interpretations"]} == PATHS
    assert all(row["kind"] == "license-document" for row in result["interpretations"])
    assert "GPL-2.0-only" not in scan_policy.APPROVED
    assert "LicenseRef-Verbatim-License-Text" not in scan_policy.APPROVED


def test_license_document_inventory_and_evidence_fail_closed(tmp_path: Path) -> None:
    from tools.compliance import license_documents

    document = json.loads((ROOT / license_documents.MANIFEST).read_text())
    for name in [license_documents.MANIFEST, *document["evidence"]]:
        target = tmp_path / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, target)
    assert set(license_documents.load(tmp_path, required=True)) == PATHS
    for name in [license_documents.MANIFEST, *document["evidence"]]:
        target = tmp_path / name
        raw = target.read_bytes()
        target.write_bytes(raw + b" ")
        with pytest.raises(ValueError, match="changed"):
            license_documents.load(tmp_path, required=True)
        target.write_bytes(raw)
