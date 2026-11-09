# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

from tools.compliance import scan_policy

ROOT = Path(__file__).resolve().parents[2]


def test_exact_calceph_and_healpix_notices_preserve_explicit_choices() -> None:
    document = json.loads((ROOT / "docs/provenance/library-license-elections.json").read_text())
    rows = [
        {
            "type": "file",
            "path": record["path"],
            "scan_errors": [],
            "sha256": hashlib.sha256((ROOT / record["path"]).read_bytes()).hexdigest(),
            "detected_license_expression_spdx": record["scan_expression"],
        }
        for record in document["records"]
    ]
    report = {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": rows,
    }
    result = scan_policy.check(ROOT, report, {}, expected={row["path"] for row in rows})
    assert result["result"] == "pass", result
    assert len(result["interpretations"]) == 61
    assert result["exceptions"] == []
    combined = next(
        row for row in result["interpretations"] if row["path"].endswith("calceph/Makefile.in")
    )
    assert combined["effective_expression"] == "CECILL-2.1 AND FSFULLRWD"


def test_library_elections_reject_changed_sources_expressions_and_evidence(tmp_path: Path) -> None:
    import shutil

    import pytest

    from tools.compliance import library_grants

    records = library_grants.load(ROOT, required=True)
    for name, record in records.items():
        content = (ROOT / name).read_bytes()
        expression = record["scan_expression"]
        assert library_grants.resolve(records, name, content, expression)
        assert library_grants.resolve(records, name, content + b" ", expression) is None
        assert library_grants.resolve(records, name, content, "MIT") is None
        assert library_grants.resolve(records, name + ".other", content, expression) is None
    document = json.loads((ROOT / library_grants.MANIFEST).read_text())
    for name in [library_grants.MANIFEST, *document["evidence"]]:
        target = tmp_path / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, target)
    assert len(library_grants.load(tmp_path, required=True)) == 61
    target = tmp_path / library_grants.MANIFEST
    target.write_bytes(target.read_bytes() + b" ")
    with pytest.raises(ValueError, match="inventory changed"):
        library_grants.load(tmp_path, required=True)
    shutil.copyfile(ROOT / library_grants.MANIFEST, target)
    for name in document["evidence"]:
        target = tmp_path / name
        target.write_bytes(target.read_bytes() + b" ")
        with pytest.raises(ValueError, match="evidence changed"):
            library_grants.load(tmp_path, required=True)
        shutil.copyfile(ROOT / name, target)
