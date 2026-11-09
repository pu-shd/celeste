# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import hashlib
from pathlib import Path
from typing import Any

from tools.compliance.branding_footprint import compare


def blob(text: str) -> dict[str, str]:
    data = text.encode()
    digest = hashlib.sha1(
        b"blob " + str(len(data)).encode() + b"\0" + data, usedforsecurity=False
    ).hexdigest()
    return {"mode": "100644", "git_blob_sha1": digest}


def inventory() -> dict[str, Any]:
    return {
        "files": {
            "unit.pas": {"upstream": blob("upstream"), "prebrand": blob("fork")},
            "language/en.po": {"upstream": blob("translation"), "prebrand": blob("translation")},
            "retired.pas": {"upstream": blob("retired"), "prebrand": None},
        },
        "frozen": {"CHANGES.md": hashlib.sha256(b"frozen").hexdigest()},
    }


def tree(root: Path) -> None:
    (root / "unit.pas").write_text("fork")
    (root / "language").mkdir()
    (root / "language/en.po").write_text("translation")
    (root / "CHANGES.md").write_text("frozen")


def test_prebrand_changes_are_reported_without_becoming_branding_changes(tmp_path: Path) -> None:
    tree(tmp_path)
    result = compare(tmp_path, inventory(), {})
    assert result["result"] == "pass"
    assert result["rebrand_modified"] == []
    assert result["upstream_modified"] == ["unit.pas"]
    assert result["retired"] == ["retired.pas"]


def test_every_new_upstream_edit_requires_a_reason_and_is_reported(tmp_path: Path) -> None:
    tree(tmp_path)
    (tmp_path / "unit.pas").write_text("branding reference")
    assert compare(tmp_path, inventory(), {})["result"] == "fail"
    result = compare(tmp_path, inventory(), {"unit.pas": "Reference the canonical branding unit"})
    assert result["result"] == "pass"
    assert result["rebrand_modified"] == ["unit.pas"]


def test_unexpected_resurrection_and_stale_allowlist_fail(tmp_path: Path) -> None:
    tree(tmp_path)
    assert (
        compare(tmp_path, inventory(), {"unit.pas": "Reference the canonical branding unit"})[
            "result"
        ]
        == "fail"
    )
    (tmp_path / "retired.pas").write_text("retired")
    result = compare(tmp_path, inventory(), {})
    assert result["result"] == "fail"
    assert "retired.pas" in result["rebrand_modified"]


def test_upstream_po_and_frozen_notices_cannot_be_changed_by_an_allowlist(tmp_path: Path) -> None:
    tree(tmp_path)
    (tmp_path / "language/en.po").write_text("changed translation")
    assert (
        compare(tmp_path, inventory(), {"language/en.po": "Attempt to alter a translation"})[
            "result"
        ]
        == "fail"
    )
    (tmp_path / "language/en.po").write_text("translation")
    (tmp_path / "CHANGES.md").write_text("rewritten")
    assert compare(tmp_path, inventory(), {})["result"] == "fail"
