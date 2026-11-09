# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

from tools.compliance import modification_notices


def blob(content: bytes) -> str:
    return hashlib.sha1(
        b"blob " + str(len(content)).encode() + b"\0" + content, usedforsecurity=False
    ).hexdigest()


def test_changed_source_requires_dated_notice_and_preserves_retirement(tmp_path: Path) -> None:
    original = b"unit unchanged;\n"
    baseline = {
        "schema_version": 1,
        "original_commit": "a" * 40,
        "files": {
            "unit.pas": {"git_blob_sha1": blob(original), "mode": "100644"},
            "retired.pas": {"git_blob_sha1": blob(original), "mode": "100644"},
        },
    }
    (tmp_path / "CHANGES.md").write_text("Modified by catoastro contributors, 2026\n" + "a" * 40)
    (tmp_path / "baseline.json").write_text(json.dumps(baseline))
    source = tmp_path / "unit.pas"
    source.write_bytes(original)
    assert modification_notices.check(tmp_path, tmp_path / "baseline.json")["result"] == "pass"
    source.write_bytes(original + b"// changed\n")
    assert modification_notices.check(tmp_path, tmp_path / "baseline.json")["result"] == "fail"
    source.write_bytes(b"{ Modified by catoastro contributors, 2026. }\n" + original)
    report = modification_notices.check(tmp_path, tmp_path / "baseline.json")
    assert report["result"] == "pass"
    assert report["modified"] == ["unit.pas"]
    assert report["retired"] == ["retired.pas"]
    source.write_bytes(original + b"// changed\n")
    sidecar = tmp_path / "unit.pas.license"
    sidecar.write_text("Modified by catoastro contributors, 2026\n")
    assert modification_notices.check(tmp_path, tmp_path / "baseline.json")["result"] == "fail"
    sidecar.write_text(
        sidecar.read_text() + "SPDX-License-Identifier: GPL-3.0-or-later\n"
        "SPDX-FileCopyrightText: 2026 catoastro contributors\n"
    )
    assert modification_notices.check(tmp_path, tmp_path / "baseline.json")["result"] == "pass"
    (tmp_path / "CHANGES.md").unlink()
    assert modification_notices.check(tmp_path, tmp_path / "baseline.json")["result"] == "fail"


def test_all_modified_original_files_have_notices() -> None:
    root = Path(__file__).resolve().parents[2]
    result = modification_notices.check(root, root / "docs/provenance/modification-baseline.json")
    assert result["result"] == "pass", result
    assert len(result["modified"]) > 200


def test_original_baseline_cannot_be_rewritten(tmp_path: Path) -> None:
    import pytest

    root = Path(__file__).resolve().parents[2]
    source = root / "docs/provenance/modification-baseline.json"
    target = tmp_path / source.name
    document = json.loads(source.read_text())
    document["files"].pop("skychart/cdc.lpr")
    target.write_text(json.dumps(document))
    with pytest.raises(ValueError, match="baseline changed"):
        modification_notices.check(tmp_path, target)
