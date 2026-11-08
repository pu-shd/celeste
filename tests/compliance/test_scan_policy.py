# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors

from hashlib import sha256
from pathlib import Path
from typing import Any

import pytest

from tools.compliance.scan_policy import check, compatible, load_allowlist


@pytest.mark.parametrize(
    "expression,expected",
    [
        ("GPL-2.0-or-later", True),
        ("GPL-3.0-or-later", True),
        ("GPL-2.0-only", False),
        ("MIT AND BSD-3-Clause", True),
        ("GPL-2.0-only OR MIT", True),
        ("GPL-2.0-only AND MIT", False),
        ("(GPL-2.0-only OR MIT) AND Apache-2.0", True),
        ("LicenseRef-Unknown", False),
        ("MPL-1.1", False),
        ("", False),
        ("MIT OR", False),
        ("MIT nonsense BSD-3-Clause", False),
        ("MIT WITH LicenseRef-Unknown", False),
    ],
)
def test_compatibility_is_structural(expression: str, expected: bool) -> None:
    assert compatible(expression) is expected


def scan(root: Path, expression: str | None = "GPL-3.0-or-later") -> dict[str, Any]:
    path = root / "skychart/new.pas"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("unit test; interface implementation end.")
    return {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": [
            {
                "path": "skychart/new.pas",
                "type": "file",
                "sha256": sha256(path.read_bytes()).hexdigest(),
                "detected_license_expression_spdx": expression,
                "scan_errors": [],
            }
        ],
    }


def test_clean_scan_passes(tmp_path: Path) -> None:
    doc = scan(tmp_path)
    result = check(tmp_path, doc, {}, expected={"skychart/new.pas"})
    assert result["result"] == "pass"
    assert result["files"] == 1
    assert result["exceptions"] == []


@pytest.mark.parametrize(
    "change", ["empty", "missing", "unparsed", "error", "hash", "unknown", "incompatible"]
)
def test_missing_or_unsafe_license_evidence_fails(tmp_path: Path, change: str) -> None:
    doc = scan(tmp_path)
    if change == "empty":
        doc["files"] = []
    elif change == "missing":
        doc["files"][0]["path"] = "skychart/other.pas"
    elif change == "unparsed":
        del doc["headers"]
    elif change == "error":
        doc["files"][0]["scan_errors"] = ["scan failed"]
    elif change == "hash":
        (tmp_path / "skychart/new.pas").write_text("changed after scanning")
    elif change == "unknown":
        doc["files"][0]["detected_license_expression_spdx"] = None
    else:
        doc["files"][0]["detected_license_expression_spdx"] = "GPL-2.0-only"
    result = check(tmp_path, doc, {}, expected={"skychart/new.pas"})
    assert result["result"] == "fail"
    assert result["errors"]


def test_known_existing_finding_is_bound_to_hash_and_expression(tmp_path: Path) -> None:
    doc = scan(tmp_path, "MPL-1.1")
    row = doc["files"][0]
    allowed = {
        row["path"]: {
            "sha256": row["sha256"],
            "expression": "MPL-1.1",
            "issue": "https://github.com/pu-shd/cartes/issues/10",
        }
    }
    result = check(tmp_path, doc, allowed, expected={row["path"]})
    assert result["result"] == "pass-with-known-exceptions"
    assert result["release_approved"] is False
    doc["files"][0]["detected_license_expression_spdx"] = "LicenseRef-Other"
    assert check(tmp_path, doc, allowed, expected={row["path"]})["result"] == "fail"


def test_scan_cannot_omit_a_source_file(tmp_path: Path) -> None:
    doc = scan(tmp_path)
    assert (
        check(tmp_path, doc, {}, expected={"skychart/new.pas", "skychart/missing.pas"})["result"]
        == "fail"
    )


def test_scan_paths_cannot_escape_the_source_tree(tmp_path: Path) -> None:
    doc = scan(tmp_path)
    doc["files"][0]["path"] = "../outside.pas"
    assert check(tmp_path, doc, {}, expected={"skychart/new.pas"})["result"] == "fail"


def test_unparsed_expression_cannot_be_grandfathered(tmp_path: Path) -> None:
    doc = scan(tmp_path, "MIT OR")
    row = doc["files"][0]
    allowed = {
        row["path"]: {
            "sha256": row["sha256"],
            "expression": "MIT OR",
            "issue": "https://github.com/pu-shd/cartes/issues/27",
        }
    }
    assert check(tmp_path, doc, allowed, expected={row["path"]})["result"] == "fail"


def test_scan_exception_inventory_cannot_grow(tmp_path: Path) -> None:
    doc = scan(tmp_path, "MPL-1.1")
    row = doc["files"][0]
    allowed = {
        row["path"]: {
            "sha256": row["sha256"],
            "expression": "MPL-1.1",
            "issue": "https://github.com/pu-shd/cartes/issues/10",
        }
    }
    result = check(tmp_path, doc, allowed, expected={row["path"]}, baseline={})
    assert result["result"] == "fail"
    assert any("new exception" in e for e in result["errors"])


def test_explicit_empty_file_result_has_no_software_license(tmp_path: Path) -> None:
    doc = scan(tmp_path, None)
    (tmp_path / "skychart/new.pas").write_bytes(b"")
    doc["files"][0].update(sha256=None, size=0, file_type="empty")
    peer = tmp_path / "skychart/peer.pas"
    peer.write_text("unit peer; interface implementation end.")
    doc["files"].append(
        {
            "path": "skychart/peer.pas",
            "type": "file",
            "scan_errors": [],
            "sha256": sha256(peer.read_bytes()).hexdigest(),
            "detected_license_expression_spdx": "GPL-3.0-or-later",
        }
    )
    result = check(tmp_path, doc, {}, expected={"skychart/new.pas", "skychart/peer.pas"})
    assert result["result"] == "pass"


def test_empty_file_does_not_allow_missing_hash_field(tmp_path: Path) -> None:
    doc = scan(tmp_path, None)
    (tmp_path / "skychart/new.pas").write_bytes(b"")
    doc["files"][0].update(size=0, file_type="empty")
    del doc["files"][0]["sha256"]
    assert check(tmp_path, doc, {}, expected={"skychart/new.pas"})["result"] == "fail"


def test_only_empty_source_files_cannot_prove_a_scan(tmp_path: Path) -> None:
    doc = scan(tmp_path, None)
    (tmp_path / "skychart/new.pas").write_bytes(b"")
    doc["files"][0].update(sha256=None, size=0, file_type="empty")
    assert check(tmp_path, doc, {}, expected={"skychart/new.pas"})["result"] == "fail"


@pytest.mark.parametrize(
    "document",
    [
        {},
        {"schema_version": 1, "licenses": "MIT"},
        {"schema_version": 1, "licenses": []},
        {"schema_version": 1, "licenses": ["MPL-1.1"]},
        {"schema_version": 1, "licenses": ["MIT", "MIT"]},
    ],
)
def test_invalid_allowlist_fails_at_startup(tmp_path: Path, document: dict[str, Any]) -> None:
    import json

    path = tmp_path / "allowlist.json"
    path.write_text(json.dumps(document))
    with pytest.raises(ValueError):
        load_allowlist(path)


@pytest.mark.parametrize("change", ["missing_expression", "invalid_issue"])
def test_incomplete_known_findings_never_allow_unknown_code(tmp_path: Path, change: str) -> None:
    doc = scan(tmp_path, None)
    row = doc["files"][0]
    record = {
        "sha256": row["sha256"],
        "expression": None,
        "issue": "https://github.com/pu-shd/cartes/issues/27",
    }
    if change == "missing_expression":
        del record["expression"]
    else:
        record["issue"] = "not-a-task-reference"
    result = check(tmp_path, doc, {row["path"]: record}, expected={row["path"]})
    assert result["result"] == "fail"
