# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import hashlib
from pathlib import Path
from typing import Any

from tools.compliance.branding_footprint import compare


def test_readable_report_preserves_reasons_features_and_retired_paths(tmp_path: Path) -> None:
    from tools.compliance.branding_footprint import readable_report

    tree(tmp_path)
    (tmp_path / "unit.pas").write_text("feature implementation")
    result = compare(tmp_path, inventory(), {}, feature_changes=feature())
    report = readable_report(result)
    assert "PASS" in report
    assert "unit.pas" in report and "Resolve retained HR references" in report
    assert "retired.pas" in report and "retired" in report
    assert "#117" in report and "default-star-inputs.md" in report


def test_readable_report_shows_branding_reasons_and_gate_failures(tmp_path: Path) -> None:
    from tools.compliance.branding_footprint import readable_report

    tree(tmp_path)
    (tmp_path / "unit.pas").write_text("branding reference")
    result = compare(tmp_path, inventory(), {"unit.pas": "Reference the canonical branding unit"})
    assert "Reference the canonical branding unit" in readable_report(result)
    failed = compare(tmp_path, inventory(), {})
    assert "FAIL" in readable_report(failed)
    assert "unallowlisted upstream branding edit" in readable_report(failed)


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


def feature(*, after: dict[str, str] | None = None) -> dict[str, Any]:
    return {
        "unit.pas": {
            "before": blob("fork"),
            "after": after or blob("feature implementation"),
            "issue": 117,
            "reason": "Resolve retained HR references through the free catalog.",
            "evidence": "docs/provenance/default-star-inputs.md",
        }
    }


def test_feature_changes_are_exactly_pinned_and_reported_separately(tmp_path: Path) -> None:
    tree(tmp_path)
    (tmp_path / "unit.pas").write_text("feature implementation")
    result = compare(tmp_path, inventory(), {}, feature_changes=feature())
    assert result["result"] == "pass"
    assert result["rebrand_modified"] == []
    assert result["feature_modified"] == ["unit.pas"]
    assert result["upstream_modified"] == ["unit.pas"]


def test_feature_allowance_cannot_hide_a_later_unreviewed_edit(tmp_path: Path) -> None:
    tree(tmp_path)
    (tmp_path / "unit.pas").write_text("unexpected later edit")
    assert compare(tmp_path, inventory(), {}, feature_changes=feature())["result"] == "fail"


def test_feature_before_identity_and_stale_entries_fail(tmp_path: Path) -> None:
    tree(tmp_path)
    assert compare(tmp_path, inventory(), {}, feature_changes=feature())["result"] == "fail"
    (tmp_path / "unit.pas").write_text("feature implementation")
    changed = feature()
    changed["unit.pas"]["before"] = blob("wrong baseline")
    assert compare(tmp_path, inventory(), {}, feature_changes=changed)["result"] == "fail"


def test_feature_entries_cannot_change_translations_or_resurrect_retired_source(
    tmp_path: Path,
) -> None:
    tree(tmp_path)
    (tmp_path / "language/en.po").write_text("changed translation")
    changes = {
        "language/en.po": {
            **feature()["unit.pas"],
            "before": blob("translation"),
            "after": blob("changed translation"),
        }
    }
    assert compare(tmp_path, inventory(), {}, feature_changes=changes)["result"] == "fail"
    (tmp_path / "language/en.po").write_text("translation")
    (tmp_path / "retired.pas").write_text("retired")
    changes = {"retired.pas": {**feature()["unit.pas"], "before": None, "after": blob("retired")}}
    assert compare(tmp_path, inventory(), {}, feature_changes=changes)["result"] == "fail"


def test_feature_retirement_is_exact_and_frozen_notices_stay_frozen(tmp_path: Path) -> None:
    tree(tmp_path)
    (tmp_path / "unit.pas").unlink()
    changes = feature()
    changes["unit.pas"]["after"] = None
    result = compare(tmp_path, inventory(), {}, feature_changes=changes)
    assert result["result"] == "pass" and result["feature_modified"] == ["unit.pas"]
    (tmp_path / "CHANGES.md").write_text("altered")
    assert compare(tmp_path, inventory(), {}, feature_changes=changes)["result"] == "fail"
