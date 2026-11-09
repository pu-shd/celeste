from __future__ import annotations

import argparse
import copy
import json
from dataclasses import replace
from pathlib import Path

import pytest

from cartes import cli, locks, upstream
from cartes.errors import CartesError
from tests.fakes import FakeRunner


def old_fork(repo_root: Path) -> locks.UpstreamLock:
    lock = locks.load_upstream(repo_root)
    raw = copy.deepcopy(lock.raw)
    raw["based_on"] = {
        "url": "https://github.com/pchev/skychart.git",
        "ref": "refs/tags/4.3-5054",
        "commit": "a" * 40,
    }
    raw["upstream_version"] = "4.3-5054"
    return replace(lock, raw=raw, upstream_version="4.3-5054")


def newer() -> FakeRunner:
    return FakeRunner().on("git", "ls-remote", out="b" * 40 + "\trefs/tags/4.3-5056\n")


def test_fork_notice_never_replaces_the_fork_pin(repo_root: Path) -> None:
    lock = old_fork(repo_root)
    before = copy.deepcopy(lock.raw)
    proposal = upstream.fork_proposal(newer(), lock)
    assert proposal is not None
    assert proposal["kind"] == "fork-merge"
    assert proposal["from"] == "4.3-5054" and proposal["to"] == "4.3-5056"
    assert proposal["upstream"]["commit"] == "b" * 40
    assert proposal["fork"]["commit"] == lock.source("skychart").commit
    assert lock.raw == before


@pytest.mark.parametrize(
    "commit,expected", [("a" * 40, "current"), ("b" * 40, "moved"), ("unparsed", "invalid")]
)
def test_current_or_changed_upstream_tag_fails_closed(
    repo_root: Path, commit: str, expected: str
) -> None:
    lock = old_fork(repo_root)
    runner = FakeRunner().on("git", "ls-remote", out=commit + "\trefs/tags/4.3-5054\n")
    if expected == "current":
        assert upstream.fork_proposal(runner, lock) is None
    else:
        with pytest.raises(CartesError):
            upstream.fork_proposal(runner, lock)


def test_cli_writes_notice_and_preserves_lock_bytes(
    tmp_path: Path, repo_root: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    lock = old_fork(repo_root)
    target = tmp_path / "upstream.lock.json"
    target.write_bytes(b"unchanged lock fixture\n")
    monkeypatch.setattr(locks, "load_upstream", lambda _: lock)
    monkeypatch.setattr(cli, "SubprocessRunner", newer)
    result = cli.cmd_upstream_check(
        argparse.Namespace(repo_root=tmp_path, write=True, open_issue=False)
    )
    assert result["kind"] == "fork-merge"
    assert target.read_bytes() == b"unchanged lock fixture\n"
    assert json.loads((tmp_path / "upstream-merge-proposal.json").read_text())["to"] == "4.3-5056"


@pytest.mark.parametrize("existing", [True, False])
def test_notice_creation_is_idempotent_and_uses_argument_lists(
    repo_root: Path, existing: bool
) -> None:
    proposal = upstream.fork_proposal(newer(), old_fork(repo_root))
    assert proposal is not None
    runner = FakeRunner().on(
        "gh",
        "issue",
        "list",
        out='[{"number":123,"url":"https://github.com/pu-shd/cartes/issues/123"}]'
        if existing
        else "[]",
    )
    runner.on("gh", "issue", "create", out="https://github.com/pu-shd/cartes/issues/124\n")
    result = upstream.open_fork_notice(runner, "pu-shd/cartes", proposal)
    assert result["created"] is not existing
    assert bool(runner.called("gh", "issue", "create")) is not existing
    assert not runner.called("git", "push")


def test_workflow_opens_issues_instead_of_main_lock_pr(repo_root: Path) -> None:
    text = (repo_root / ".github/workflows/upstream-check.yml").read_text()
    assert "--open-issue" in text
    assert "issues: write" in text
    assert "gh pr create" not in text and "git push" not in text


def test_missing_newest_tag_does_not_propose_a_downgrade(repo_root: Path) -> None:
    runner = FakeRunner().on("git", "ls-remote", out="b" * 40 + "\trefs/tags/4.3-5053\n")
    with pytest.raises(CartesError, match="regressed"):
        upstream.fork_proposal(runner, old_fork(repo_root))
