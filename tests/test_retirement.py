from __future__ import annotations

import hashlib
from pathlib import Path

import pytest

from cartes.errors import IntegrityError
from cartes.retirement import decode_evidence, encode_evidence, require_complete, rewrite_links


def test_native_transfer_allows_only_github_reference_qualification() -> None:
    from cartes.retirement import verify_transfer

    original = {
        "title": "Task",
        "state": "closed",
        "created_at": "2026-11-08T00:00:00Z",
        "user": {"login": "owner"},
        "body": "See PR #52",
        "labels": [],
        "assignees": [],
    }
    url = "https://github.com/pu-shd/celeste/issues/62"
    current = {
        **original,
        "body": "See PR pu-shd/cartes#52",
        "html_url": url,
    }
    comment = {
        "id": 111,
        "body": "Fixed in #52",
        "user": {"login": "owner"},
        "created_at": "2026-11-08T00:00:00Z",
    }
    transferred = {
        **comment,
        "id": 222,
        "body": "Fixed in pu-shd/cartes#52",
        "html_url": url + "#issuecomment-222",
    }
    assert verify_transfer(original, current, [comment], [transferred]) == {
        "111": transferred["html_url"]
    }
    with pytest.raises(IntegrityError):
        verify_transfer(
            original, {**current, "body": "Changed requirement"}, [comment], [transferred]
        )
    with pytest.raises(IntegrityError):
        verify_transfer(original, current, [comment], [])
    moved = {"52": "https://github.com/pu-shd/celeste/issues/150"}
    changed = {**current, "body": "See PR pu-shd/celeste#150"}
    assert verify_transfer(original, changed, [], [], moved_issues=moved) == {}
    original_comment = {**comment, "body": "Owner approval: #issuecomment-111"}
    moved_comment = {**transferred, "body": "Owner approval: #issuecomment-222"}
    assert verify_transfer(original, current, [original_comment], [moved_comment]) == {
        "111": transferred["html_url"]
    }


def test_archive_chunks_restore_exact_binary_bytes() -> None:
    original = bytes(range(256)) * 300
    comments = encode_evidence("logs.zip", original, chunk_size=4000)
    assert len(comments) > 1
    assert decode_evidence(comments[::-1], hashlib.sha256(original).hexdigest()) == original


@pytest.mark.parametrize("mutation", ["missing", "duplicate", "corrupt"])
def test_archive_restore_rejects_incomplete_or_changed_chunks(mutation: str) -> None:
    import hashlib

    data = b"original proof" * 1000
    chunks = encode_evidence("proof.zip", data, chunk_size=4000)
    if mutation == "missing":
        chunks.pop()
    elif mutation == "duplicate":
        chunks.append(chunks[0])
    else:
        chunks[0] = chunks[0].replace("b3Jp", "XXXX", 1)
    with pytest.raises(IntegrityError):
        decode_evidence(chunks, hashlib.sha256(data).hexdigest())


def test_links_use_frozen_cartes_refs_and_correct_issue_namespace() -> None:
    mapping = {
        "issues": {"49": "https://github.com/pu-shd/celeste/issues/95"},
        "pulls": {"92": "https://github.com/pu-shd/celeste/issues/150"},
        "runs": {"123": "https://github.com/pu-shd/celeste/issues/200"},
        "refs": {"main": "a" * 40, "plan/catoastro": "b" * 40},
        "comments": {"111": "https://github.com/pu-shd/celeste/issues/95#issuecomment-111"},
    }
    source = (
        "https://github.com/pu-shd/cartes/issues/49#issuecomment-111 "
        "https://github.com/pu-shd/cartes/pull/92 "
        "https://github.com/pu-shd/cartes/actions/runs/123/job/456 "
        "https://github.com/pu-shd/cartes/blob/main/docs/licenses.md#details "
        "https://github.com/pu-shd/cartes/blob/plan/catoastro/docs/plans/catoastro.md "
        "https://github.com/pu-shd/celeste/issues/49"
    )
    changed = rewrite_links(source, mapping)
    assert "celeste/issues/95#issuecomment-111" in changed
    assert "celeste/issues/150" in changed
    assert "celeste/issues/200" in changed
    assert f"celeste/blob/{'a' * 40}/docs/licenses.md#details" in changed
    assert f"celeste/blob/{'b' * 40}/docs/plans/catoastro.md" in changed
    assert "celeste/issues/49" in changed
    assert "github.com/pu-shd/cartes" not in changed


def test_unknown_evidence_link_fails_instead_of_guessing() -> None:
    with pytest.raises(IntegrityError):
        rewrite_links("https://github.com/pu-shd/cartes/actions/runs/999", {})


def test_transfer_generated_celeste_link_repairs_the_old_comment_id() -> None:
    mapping = {"comments": {"111": "https://github.com/pu-shd/celeste/issues/100#issuecomment-222"}}
    assert (
        rewrite_links("https://github.com/pu-shd/celeste/issues/100#issuecomment-111", mapping)
        == mapping["comments"]["111"]
    )
    assert rewrite_links(
        "https://github.com/pu-shd/celeste/issues/40#issuecomment-999", mapping
    ).endswith("issuecomment-999")


def test_old_pr_reference_rewrites_match_only_verified_transfer_identities() -> None:
    from cartes.retirement import normalize_tracking_text

    original = (
        "Owner approval: https://github.com/pu-shd/cartes/issues/40#issuecomment-111. "
        "Completes #40."
    )
    current = (
        "Owner approval: https://github.com/pu-shd/celeste/issues/100#issuecomment-111. "
        "Completes pu-shd/celeste#100."
    )
    moved = {"40": "https://github.com/pu-shd/celeste/issues/100"}
    assert normalize_tracking_text(original, moved_issues=moved) == normalize_tracking_text(
        current, moved_issues=moved
    )
    assert normalize_tracking_text(
        "Changed requirement", moved_issues=moved
    ) != normalize_tracking_text(original, moved_issues=moved)


def test_link_rewrite_preserves_sentence_punctuation() -> None:
    mapping = {"issues": {"49": "https://github.com/pu-shd/celeste/issues/109"}}
    assert rewrite_links("See https://github.com/pu-shd/cartes/issues/49.", mapping).endswith(
        "/109."
    )


def test_deleted_file_link_uses_verified_historical_override() -> None:
    old = "https://github.com/pu-shd/cartes/blob/catoastro/docs/plans/catoastro.md"
    target = "https://github.com/pu-shd/celeste/blob/" + "b" * 40 + "/docs/plans/catoastro.md"
    assert rewrite_links(old, {"refs": {"catoastro": "a" * 40}, "urls": {old: target}}) == target


def test_reference_rewrite_keeps_code_and_source_pr_numbers() -> None:
    from cartes.retirement import rewrite_references

    mapping = {
        "issues": {"49": "https://github.com/pu-shd/celeste/issues/109"},
        "pulls": {"52": "https://github.com/pu-shd/celeste/issues/150"},
    }
    text = "Follow #49 and pu-shd/cartes#52. Source PR #49 stays. `#49`\n```text\n#49\n```\n"
    result = rewrite_references(text, mapping, legacy_numbers={"49", "52"})
    assert "[Cartes #49](https://github.com/pu-shd/celeste/issues/109)" in result
    assert "[Cartes #52](https://github.com/pu-shd/celeste/issues/150)" in result
    assert "Source PR #49 stays" in result
    assert "`#49`" in result and "```text\n#49\n```" in result


def test_historical_closing_references_do_not_close_migrated_open_tasks() -> None:
    from cartes.retirement import historical_references

    assert (
        historical_references("Closes pu-shd/cartes#49") == "Historical reference: pu-shd/cartes#49"
    )
    assert (
        historical_references("Fixes https://github.com/pu-shd/cartes/issues/47")
        == "Historical reference: https://github.com/pu-shd/cartes/issues/47"
    )
    assert historical_references("Closes #1") == "Closes #1"
    assert (
        historical_references("**Closes** pu-shd/cartes#49")
        == "**Historical reference:** pu-shd/cartes#49"
    )


def test_retirement_gate_requires_verified_records_and_green_ci() -> None:
    report = {
        "source_id": 123,
        "source_repository": "pu-shd/cartes",
        "target_repository": "pu-shd/celeste",
        "target_private": True,
        "target_independent": True,
        "inventories": {"issues": [49], "pulls": [92], "runs": [123], "artifacts": [5]},
        "verified": {"issues": [49], "pulls": [92], "runs": [123], "artifacts": [5]},
        "git_reachable": True,
        "wiki_preserved": True,
        "links_verified": True,
        "source_ci": "success",
        "packaging_ci": "success",
        "open_source_prs": 0,
    }
    require_complete(report, expected_source_id=123)
    for key in (
        "git_reachable",
        "wiki_preserved",
        "links_verified",
        "target_private",
        "target_independent",
    ):
        with pytest.raises(IntegrityError):
            require_complete({**report, key: False}, expected_source_id=123)
    with pytest.raises(IntegrityError):
        require_complete({**report, "packaging_ci": "in_progress"}, expected_source_id=123)
    with pytest.raises(IntegrityError):
        require_complete({**report, "verified": {}}, expected_source_id=123)
    with pytest.raises(IntegrityError):
        require_complete(report, expected_source_id=999)


def test_restore_cli_checks_download_before_writing_and_refuses_overwrite(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, capsys: pytest.CaptureFixture[str]
) -> None:
    import json
    from unittest.mock import Mock

    from cartes import retirement
    from cartes.runner import Result

    data = b"historical evidence"
    digest = hashlib.sha256(data).hexdigest()
    comments = [[{"body": value} for value in encode_evidence("evidence.zip", data)]]
    runner = Mock()
    runner.run.return_value = Result([], 0, json.dumps(comments), "")
    monkeypatch.setattr("cartes.runner.SubprocessRunner", lambda: runner)
    output = tmp_path / "new" / "evidence.zip"
    monkeypatch.setattr(
        "sys.argv", ["restore", "--issue", "61", "--sha256", digest, "--output", str(output)]
    )
    retirement.main()
    assert output.read_bytes() == data
    assert "PASS: restored" in capsys.readouterr().out
    with pytest.raises(FileExistsError):
        retirement.main()
    assert output.read_bytes() == data


def test_preserved_transfer_links_follow_the_celeste_repository_rename() -> None:
    from cartes.retirement import normalize_tracking_text

    old = "https://github.com/pu-shd/navceleste"
    new = "https://github.com/pu-shd/celeste"
    text = f"See {old}/issues/84, and keep {old}-archive."
    assert rewrite_links(text, {}) == f"See {new}/issues/84, and keep {old}-archive."
    moved = {"24": f"{new}/issues/84"}
    assert normalize_tracking_text("See pu-shd/navceleste#84", moved_issues=moved) == "See #24"
