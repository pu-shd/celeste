# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors

from hashlib import sha256
from pathlib import Path
from typing import Any

import pytest

from tools.compliance.reuse_policy import check


def report(path: str) -> dict[str, Any]:
    return {
        "lint_version": "1.0",
        "reuse_spec_version": "3.3",
        "reuse_tool_version": "6.3.0",
        "files": [{"path": path, "copyrights": [], "spdx_expressions": []}],
        "non_compliant": {"missing_copyright_info": [path], "missing_licensing_info": [path]},
        "summary": {"files_total": 1, "compliant": False},
    }


def exception(root: Path) -> dict[str, Any]:
    (root / "old.pas").write_text("unlicensed original")
    return {
        "old.pas": {
            "sha256": sha256((root / "old.pas").read_bytes()).hexdigest(),
            "issue": "https://github.com/pu-shd/cartes/issues/19",
            "reason": "Existing encumbered component; replacement required",
        }
    }


def test_exact_existing_exception_is_reported_explicitly(tmp_path: Path) -> None:
    allowed = exception(tmp_path)
    result = check(tmp_path, report("old.pas"), allowed)
    assert result["result"] == "pass-with-known-exceptions"
    assert result["exceptions"] == ["old.pas"]
    assert result["release_approved"] is False


@pytest.mark.parametrize("change", ["new", "modified", "global", "empty", "truncated"])
def test_new_unknown_or_unparsed_results_fail(tmp_path: Path, change: str) -> None:
    allowed = exception(tmp_path)
    doc = report("old.pas")
    if change == "new":
        doc = report("new.pas")
    elif change == "modified":
        (tmp_path / "old.pas").write_text("modified unlicensed code")
    elif change == "global":
        doc["non_compliant"]["missing_licenses"] = ["GPL-3.0-or-later"]
    elif change == "empty":
        doc["files"] = []
    else:
        del doc["non_compliant"]
    result = check(tmp_path, doc, allowed)
    assert result["result"] == "fail"
    assert result["errors"]


def test_clean_metadata_has_no_exceptions(tmp_path: Path) -> None:
    doc = report("new.pas")
    doc["non_compliant"] = {}
    doc["summary"]["compliant"] = True
    doc["files"][0]["copyrights"] = [{"value": "2026 catoastro contributors"}]
    doc["files"][0]["spdx_expressions"] = [{"value": "GPL-3.0-or-later", "is_valid": True}]
    result = check(tmp_path, doc, {})
    assert result["result"] == "pass"
    assert result["release_approved"] is True


def test_unexpected_global_error_is_not_ignored(tmp_path: Path) -> None:
    allowed = exception(tmp_path)
    doc = report("old.pas")
    doc["non_compliant"]["future_unknown_category"] = ["anything"]
    assert check(tmp_path, doc, allowed)["result"] == "fail"


def test_exception_inventory_can_only_shrink(tmp_path: Path) -> None:
    allowed = exception(tmp_path)
    result = check(tmp_path, report("old.pas"), allowed, baseline={})
    assert result["result"] == "fail"
    assert any("new exception" in e for e in result["errors"])


def test_unchanged_baseline_exception_is_allowed(tmp_path: Path) -> None:
    allowed = exception(tmp_path)
    result = check(tmp_path, report("old.pas"), allowed, baseline=allowed)
    assert result["result"] == "pass-with-known-exceptions"


def test_duplicate_file_results_fail(tmp_path: Path) -> None:
    allowed = exception(tmp_path)
    doc = report("old.pas")
    doc["files"].append(doc["files"][0])
    doc["summary"]["files_total"] = 2
    assert check(tmp_path, doc, allowed)["result"] == "fail"
