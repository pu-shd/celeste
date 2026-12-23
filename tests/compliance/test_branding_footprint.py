# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import hashlib
from pathlib import Path
from typing import Any

import pytest

from tools.compliance.branding_footprint import compare, readable_report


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


def merge(**changes: Any) -> list[dict[str, Any]]:
    entry = {
        "before": blob("fork"),
        "after": blob("fork with upstream fix"),
        "upstream_before": blob("upstream"),
        "upstream_after": blob("upstream fix"),
    }
    entry.update(changes)
    return [
        {
            "tag": "upstream/4.3-5065",
            "commit": "9679815d1063e55902353d682d431e5cdd36376c",
            "issues": [213, 214],
            "evidence": "merge.md",
            "files": {"unit.pas": entry},
        }
    ]


def merged_tree(root: Path) -> None:
    tree(root)
    (root / "merge.md").write_text("reviewed merge evidence")
    (root / "unit.pas").write_text("fork with upstream fix")


def test_unrecorded_upstream_merge_edit_fails(tmp_path: Path) -> None:
    merged_tree(tmp_path)
    result = compare(tmp_path, inventory(), {})
    assert result["result"] == "fail"
    assert "unallowlisted upstream branding edit: unit.pas" in result["errors"]


def test_recorded_upstream_merge_is_exact_and_reported(tmp_path: Path) -> None:
    from tools.compliance.branding_footprint import readable_report

    merged_tree(tmp_path)
    result = compare(tmp_path, inventory(), {}, upstream_merges=merge())
    assert result["result"] == "pass", result["errors"]
    assert result["rebrand_modified"] == []
    assert result["merge_modified"] == ["unit.pas"]
    assert result["upstream_tag"] == "upstream/4.3-5065"
    report = readable_report(result)
    assert "upstream/4.3-5065" in report and "#213" in report and "merge.md" in report


def test_upstream_merge_cannot_hide_a_later_fork_edit(tmp_path: Path) -> None:
    merged_tree(tmp_path)
    (tmp_path / "unit.pas").write_text("unreviewed later edit")
    result = compare(tmp_path, inventory(), {}, upstream_merges=merge())
    assert result["result"] == "fail"


def test_upstream_merge_keeps_existing_checks_on_the_premerge_identity(tmp_path: Path) -> None:
    merged_tree(tmp_path)
    # A merge record that starts from an unreviewed fork edit is still unallowlisted.
    records = merge(before=blob("unreviewed fork edit"))
    assert compare(tmp_path, inventory(), {}, upstream_merges=records)["result"] == "fail"
    # A feature edit followed by an upstream merge chains through both exact records.
    (tmp_path / "unit.pas").write_text("feature with upstream fix")
    records = merge(before=blob("feature implementation"), after=blob("feature with upstream fix"))
    result = compare(tmp_path, inventory(), {}, feature_changes=feature(), upstream_merges=records)
    assert result["result"] == "pass", result["errors"]
    assert result["feature_modified"] == ["unit.pas"]


@pytest.mark.parametrize(
    "bad",
    [
        {"upstream_before": blob("not the recorded upstream")},
        {"upstream_after": blob("upstream")},
        {"before": blob("fork with upstream fix")},
        {"after": None},
        {"extra": "field"},
    ],
    ids=["upstream-chain", "no-upstream-change", "no-fork-change", "retirement", "extra-key"],
)
def test_invalid_upstream_merge_entries_fail_closed(tmp_path: Path, bad: dict[str, Any]) -> None:
    merged_tree(tmp_path)
    assert compare(tmp_path, inventory(), {}, upstream_merges=merge(**bad))["result"] == "fail"


@pytest.mark.parametrize("field", ["tag", "commit", "issues", "evidence", "files", "path"])
def test_invalid_upstream_merge_records_fail_closed(tmp_path: Path, field: str) -> None:
    merged_tree(tmp_path)
    records = merge()
    record = records[0]
    if field == "tag":
        record["tag"] = "4.3-5065"
    elif field == "commit":
        record["commit"] = "abc"
    elif field == "issues":
        record["issues"] = []
    elif field == "evidence":
        record["evidence"] = "missing.md"
    elif field == "files":
        record["files"] = {}
    else:
        record["files"]["untracked.pas"] = record["files"]["unit.pas"]
    assert compare(tmp_path, inventory(), {}, upstream_merges=records)["result"] == "fail"


def test_upstream_merges_chain_in_tag_order(tmp_path: Path) -> None:
    merged_tree(tmp_path)
    (tmp_path / "unit.pas").write_text("fork with second fix")
    second = merge(
        before=blob("fork with upstream fix"),
        after=blob("fork with second fix"),
        upstream_before=blob("upstream fix"),
        upstream_after=blob("second upstream fix"),
    )[0]
    second["tag"] = "upstream/4.3-5070"
    records = [*merge(), second]
    assert compare(tmp_path, inventory(), {}, upstream_merges=records)["result"] == "pass"
    assert compare(tmp_path, inventory(), {}, upstream_merges=records[::-1])["result"] == "fail"
    assert compare(tmp_path, inventory(), {}, upstream_merges=[second])["result"] == "fail"


def test_upstream_merges_cannot_alter_frozen_notices(tmp_path: Path) -> None:
    merged_tree(tmp_path)
    (tmp_path / "CHANGES.md").write_text("new merge entry")
    assert compare(tmp_path, inventory(), {}, upstream_merges=merge())["result"] == "fail"


def test_fork_edit_is_pinned_after_its_reviewed_upstream_base(tmp_path: Path) -> None:
    merged_tree(tmp_path)
    (tmp_path / "rights.md").write_text("review evidence")
    (tmp_path / "unit.pas").write_text("reviewed fork fix")
    edits = {
        "unit.pas": {
            "after_tag": "upstream/4.3-5065",
            "before": blob("fork with upstream fix"),
            "after": blob("reviewed fork fix"),
            "issue": 109,
            "evidence": "rights.md",
        }
    }
    records = merge()
    assert (
        compare(tmp_path, inventory(), {}, upstream_merges=records, fork_edits=edits)["result"]
        == "pass"
    )
    (tmp_path / "unit.pas").write_text("unreviewed fork fix")
    assert (
        compare(tmp_path, inventory(), {}, upstream_merges=records, fork_edits=edits)["result"]
        == "fail"
    )
    second = merge(
        before=blob("reviewed fork fix"),
        after=blob("fork with second fix"),
        upstream_before=blob("upstream fix"),
        upstream_after=blob("second upstream fix"),
    )[0]
    second["tag"] = "upstream/4.3-5070"
    (tmp_path / "unit.pas").write_text("fork with second fix")
    assert (
        compare(tmp_path, inventory(), {}, upstream_merges=[*records, second], fork_edits=edits)[
            "result"
        ]
        == "pass"
    )


def test_fork_edits_after_each_upstream_merge_chain(tmp_path: Path) -> None:
    """A path edited after one merge, merged again, and edited after that keeps
    one reviewed edit per merge. With one edit allowed per path, the second
    edit could not be recorded and the gate failed every later fork change."""
    merged_tree(tmp_path)
    (tmp_path / "rights.md").write_text("review evidence")
    first = {
        "after_tag": "upstream/4.3-5065",
        "before": blob("fork with upstream fix"),
        "after": blob("reviewed fork fix"),
        "issue": 109,
        "evidence": "rights.md",
    }
    second = merge(
        before=blob("reviewed fork fix"),
        after=blob("fork with second fix"),
        upstream_before=blob("upstream fix"),
        upstream_after=blob("second upstream fix"),
    )[0]
    second["tag"] = "upstream/4.3-5070"
    later = {
        "after_tag": "upstream/4.3-5070",
        "before": blob("fork with second fix"),
        "after": blob("later fork fix"),
        "issue": 110,
        "evidence": "rights.md",
    }
    records = [*merge(), second]
    (tmp_path / "unit.pas").write_text("later fork fix")
    result = compare(
        tmp_path, inventory(), {}, upstream_merges=records, fork_edits={"unit.pas": [first, later]}
    )
    assert result["result"] == "pass", result["errors"]
    assert "#109 after upstream/4.3-5065" in readable_report(result)
    assert "#110 after upstream/4.3-5070" in readable_report(result)
    # A single edit cannot span both merges.
    assert (
        compare(tmp_path, inventory(), {}, upstream_merges=records, fork_edits={"unit.pas": first})[
            "result"
        ]
        == "fail"
    )
    # Edits must follow distinct merges, in merge order.
    for wrong in ([later, first], [first, first], []):
        assert (
            compare(
                tmp_path, inventory(), {}, upstream_merges=records, fork_edits={"unit.pas": wrong}
            )["result"]
            == "fail"
        )


def test_documented_fork_retirement_keeps_prior_review(tmp_path: Path) -> None:
    merged_tree(tmp_path)
    (tmp_path / "rights.md").write_text("review evidence")
    (tmp_path / "unit.pas").unlink()
    entry = {
        "after_tag": "upstream/4.3-5065",
        "before": blob("fork with upstream fix"),
        "after": None,
        "issue": 109,
        "evidence": "rights.md",
    }
    records = merge()
    result = compare(
        tmp_path, inventory(), {}, upstream_merges=records, fork_edits={"unit.pas": entry}
    )
    assert result["result"] == "pass", result["errors"]
    assert "unit.pas" in result["retired"]
    entry["before"] = blob("unreviewed replacement")
    assert (
        compare(tmp_path, inventory(), {}, upstream_merges=records, fork_edits={"unit.pas": entry})[
            "result"
        ]
        == "fail"
    )
