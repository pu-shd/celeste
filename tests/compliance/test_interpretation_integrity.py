# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import hashlib
import json
import shutil
from pathlib import Path
from typing import Any

import pytest

from tools.compliance.interpretations import load_interpretations, notice_digest
from tools.compliance.scan_policy import check, compatible

ROOT = Path(__file__).resolve().parents[2]


def fixture(root: Path) -> tuple[dict[str, Any], set[str]]:
    manifest = json.loads((ROOT / "docs/provenance/indi-or-later.json").read_text())
    paths = {row["path"] for row in manifest["records"]}
    paths |= {"docs/provenance/indi-or-later.json"}
    for name in paths:
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, path)
    selected = {row["path"] for row in manifest["records"] if "choice" in row}
    records = {row["path"]: row for row in manifest["records"]}
    report = {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": [
            {
                "type": "file",
                "path": name,
                "sha256": hashlib.sha256((root / name).read_bytes()).hexdigest(),
                "scan_errors": [],
                "detected_license_expression_spdx": records[name]["scan_expression"],
            }
            for name in sorted(selected)
        ],
    }
    return report, selected


def test_accepted_owner_interpretation_pins_notices_not_ordinary_caller_code(
    tmp_path: Path,
) -> None:
    report, selected = fixture(tmp_path)
    path = tmp_path / "skychart/fu_config_system.pas"
    before = notice_digest(path.read_bytes())
    path.write_bytes(path.read_bytes() + b"\n// ordinary caller integration change\n")
    assert notice_digest(path.read_bytes()) == before
    for row in report["files"]:
        row["sha256"] = hashlib.sha256((tmp_path / row["path"]).read_bytes()).hexdigest()
    accepted = load_interpretations(tmp_path)
    allowed = json.loads((ROOT / "config/scancode-known-exceptions.json").read_text())["files"]
    allowed = {key: value for key, value in allowed.items() if key in selected}
    result = check(tmp_path, report, allowed, expected=selected, interpretations=accepted)
    assert result["result"] == "pass-with-known-exceptions", result
    assert len(result["interpretations"]) == 6
    assert result["exceptions"] == ["skychart/component/indiclient/indibasedevice.pas"]
    assert not compatible("GPL-2.0-only")


@pytest.mark.parametrize(
    "change", ["notice", "grant", "authorization", "extra_path", "duplicate_notice"]
)
def test_missing_or_changed_interpretation_evidence_fails_closed(
    tmp_path: Path, change: str
) -> None:
    fixture(tmp_path)
    if change in {"notice", "duplicate_notice"}:
        path = tmp_path / "skychart/fu_config_system.pas"
        content = path.read_bytes()
        path.write_bytes(
            content.replace(b"either version 2", b"only version 2")
            if change == "notice"
            else content + content
        )
    elif change == "grant":
        path = tmp_path / "system_integration/MacOSX/readme.txt"
        path.write_bytes(path.read_bytes() + b"changed")
    else:
        path = tmp_path / "docs/provenance/indi-or-later.json"
        document = json.loads(path.read_text())
        if change == "authorization":
            document["owner_decision"] = "unapproved"
        else:
            document["records"].append({**document["records"][0], "path": "skychart/foreign.pas"})
        path.write_text(json.dumps(document))
    with pytest.raises(ValueError):
        load_interpretations(tmp_path)


def test_changed_scanner_expression_is_not_covered_by_the_owner_interpretation(
    tmp_path: Path,
) -> None:
    report, selected = fixture(tmp_path)
    report["files"][0]["detected_license_expression_spdx"] = "GPL-2.0-only AND LicenseRef-Unknown"
    result = check(
        tmp_path, report, {}, expected=selected, interpretations=load_interpretations(tmp_path)
    )
    assert result["result"] == "fail"
    assert result["errors"]


def test_notice_is_rechecked_at_scan_boundary(tmp_path: Path) -> None:
    report, selected = fixture(tmp_path)
    accepted = load_interpretations(tmp_path)
    path = tmp_path / report["files"][0]["path"]
    path.write_bytes(path.read_bytes().replace(b"either version 2", b"only version 2"))
    report["files"][0]["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
    result = check(tmp_path, report, {}, expected=selected, interpretations=accepted)
    assert result["result"] == "fail" and result["errors"]


def test_identical_notice_in_unrelated_file_is_not_owner_authorized(tmp_path: Path) -> None:
    report, selected = fixture(tmp_path)
    original = report["files"][0]
    path = "skychart/foreign.pas"
    shutil.copyfile(tmp_path / original["path"], tmp_path / path)
    report["files"].append({**original, "path": path})
    result = check(
        tmp_path,
        report,
        {},
        expected=selected | {path},
        interpretations=load_interpretations(tmp_path),
    )
    assert any(path in error for error in result["errors"])
    assert all(item["path"] != path for item in result["interpretations"])
