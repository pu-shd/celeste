from __future__ import annotations

import json
from pathlib import Path

import pytest

from cartes import gitcheck, publish
from cartes.errors import ConflictError, IntegrityError
from cartes.fsutil import sha256_file
from tests.fakes import FakeRunner

REPO = "pu-shd/cartes"
TAG = "v4.3-5054-c1"
COMMIT = "a" * 40


class FakeGitHub:
    """In-memory release with asset bytes; simulates gh and git ls-remote."""

    def __init__(
        self,
        assets: dict[str, bytes] | None = None,
        draft: bool = True,
        exists: bool = False,
        tag_commit: str | None = None,
        corrupt_downloads: bool = False,
        tag: str = TAG,
    ) -> None:
        self.assets = dict(assets or {})
        self.draft = draft
        self.exists = exists or bool(assets)
        self.tag_commit = tag_commit
        self.corrupt = corrupt_downloads
        self.tag = tag
        self.create_args: list[str] = []
        self.edit_args: list[str] = []
        self.mutations: list[str] = []

    def runner(self) -> FakeRunner:
        return (
            FakeRunner()
            .on("git", "ls-remote", fn=self._ls_remote)
            .on("gh", "release", "view", fn=self._view)
            .on("gh", "release", "create", fn=self._create)
            .on("gh", "release", "upload", fn=self._upload)
            .on("gh", "release", "download", fn=self._download)
            .on("gh", "release", "edit", fn=self._edit)
        )

    def _ls_remote(self, a: list[str]) -> tuple[int, str, str]:
        return 0, (f"{self.tag_commit}\trefs/tags/{self.tag}\n" if self.tag_commit else ""), ""

    def _view(self, a: list[str]) -> tuple[int, str, str]:
        if not self.exists:
            return 1, "", "release not found"
        return (
            0,
            json.dumps(
                {
                    "tagName": self.tag,
                    "isDraft": self.draft,
                    "url": "u",
                    "assets": [{"name": n} for n in self.assets],
                }
            ),
            "",
        )

    def _create(self, a: list[str]) -> tuple[int, str, str]:
        self.create_args = a
        self.mutations.append("create")
        self.exists = True
        self.tag_commit = a[a.index("--target") + 1]
        return 0, "", ""

    def _upload(self, a: list[str]) -> tuple[int, str, str]:
        name = Path(a[4]).name
        if name in self.assets:
            return 1, "", "asset already exists"
        self.mutations.append(f"upload {name}")
        self.assets[name] = Path(a[4]).read_bytes()
        return 0, "", ""

    def _download(self, a: list[str]) -> tuple[int, str, str]:
        name = a[a.index("--pattern") + 1]
        dest = Path(a[a.index("--dir") + 1])
        data = self.assets[name] + (b"!" if self.corrupt else b"")
        (dest / name).write_bytes(data)
        return 0, "", ""

    def _edit(self, a: list[str]) -> tuple[int, str, str]:
        self.edit_args = a
        self.mutations.append("undraft")
        self.draft = False
        return 0, "", ""


def _assets(tmp_path: Path) -> list[publish.Asset]:
    out = []
    for name, data in (("a.dmg", b"dmg"), ("src.tar.gz", b"src")):
        p = tmp_path / name
        p.write_bytes(data)
        out.append(publish.Asset(p, sha256_file(p)))
    return out


def _publish(gh: FakeGitHub, tmp_path: Path, dry_run: bool = False) -> dict[str, object]:
    notes = tmp_path / "notes.md"
    notes.write_text("n")
    return publish.publish(
        gh.runner(), REPO, gh.tag, COMMIT, _assets(tmp_path), notes, dry_run=dry_run
    )


def test_fresh_publication(tmp_path: Path) -> None:
    gh = FakeGitHub()
    result = _publish(gh, tmp_path)
    assert gh.mutations == ["create", "upload a.dmg", "upload src.tar.gz", "undraft"]
    assert result["urls"] == {
        "a.dmg": f"https://github.com/{REPO}/releases/download/{TAG}/a.dmg",
        "src.tar.gz": f"https://github.com/{REPO}/releases/download/{TAG}/src.tar.gz",
    }


def test_stable_publication_creates_a_latest_release_and_retries_safely(tmp_path: Path) -> None:
    gh = FakeGitHub(tag="v1.0.1")
    assert _publish(gh, tmp_path, dry_run=True)["create_release"]
    assert gh.mutations == []
    _publish(gh, tmp_path)
    assert "--prerelease" not in gh.create_args
    assert "--latest" in gh.edit_args
    gh.mutations.clear()
    assert _publish(gh, tmp_path)["already_published"]
    assert gh.mutations == []


def test_dry_run_makes_no_changes(tmp_path: Path) -> None:
    gh = FakeGitHub()
    result = _publish(gh, tmp_path, dry_run=True)
    assert gh.mutations == []
    assert result["upload"] == ["a.dmg", "src.tar.gz"] and result["create_release"]


def test_interrupted_upload_resumes(tmp_path: Path) -> None:
    gh = FakeGitHub(assets={"a.dmg": b"dmg"}, tag_commit=COMMIT)
    _publish(gh, tmp_path)
    assert gh.mutations == ["upload src.tar.gz", "undraft"]


def test_conflicting_existing_asset(tmp_path: Path) -> None:
    gh = FakeGitHub(assets={"a.dmg": b"other bytes"}, tag_commit=COMMIT)
    with pytest.raises(ConflictError, match="differs"):
        _publish(gh, tmp_path)
    assert gh.mutations == []


def test_unexpected_asset_and_wrong_tag(tmp_path: Path) -> None:
    with pytest.raises(ConflictError, match="unexpected assets"):
        _publish(FakeGitHub(assets={"evil.pkg": b"x"}, tag_commit=COMMIT), tmp_path)
    with pytest.raises(ConflictError, match="not packaging commit"):
        _publish(FakeGitHub(tag_commit="b" * 40), tmp_path)


def test_published_release_is_not_modified(tmp_path: Path) -> None:
    gh = FakeGitHub(assets={"a.dmg": b"dmg"}, draft=False, tag_commit=COMMIT)
    with pytest.raises(ConflictError, match="already published"):
        _publish(gh, tmp_path)


def test_download_mismatch_after_upload_blocks_publication(tmp_path: Path) -> None:
    gh = FakeGitHub(corrupt_downloads=True)
    with pytest.raises(IntegrityError, match="downloaded"):
        _publish(gh, tmp_path)
    assert "undraft" not in gh.mutations


def test_local_artifact_changed_since_verification(tmp_path: Path) -> None:
    assets = _assets(tmp_path)
    assets[0].path.write_bytes(b"swapped")
    with pytest.raises(IntegrityError, match="verified hash"):
        publish.publish(
            FakeGitHub().runner(), REPO, TAG, COMMIT, assets, tmp_path / "n", dry_run=True
        )


# ------------------------------------------------------------------ git and CI gates


def test_dirty_checkout_rejected(tmp_path: Path) -> None:
    r = FakeRunner().on("git", "status", out=" M scripts/sign.sh\n")
    with pytest.raises(IntegrityError, match="not clean"):
        gitcheck.clean_head(r, tmp_path)


def test_unmerged_commit_rejected(tmp_path: Path) -> None:
    r = (
        FakeRunner()
        .on("git", "status")
        .on("git", "rev-parse", out=COMMIT)
        .on("git", "fetch")
        .on("git", "merge-base", rc=1)
    )
    with pytest.raises(IntegrityError, match="not on origin/packaging"):
        gitcheck.clean_head(r, tmp_path)


def _checks(*runs: dict[str, str]) -> FakeRunner:
    return FakeRunner().on("gh", "api", out=json.dumps([{"check_runs": list(runs)}]))


def test_ci_checks() -> None:
    ok = {
        "name": "checks",
        "status": "completed",
        "conclusion": "success",
        "started_at": "2026-11-07T01:00:00Z",
        "html_url": "u",
    }
    old_fail = {**ok, "conclusion": "failure", "started_at": "2026-11-07T00:00:00Z"}
    assert gitcheck.required_checks_passed(_checks(old_fail, ok), REPO, COMMIT, ("checks",))
    new_fail = {**ok, "conclusion": "failure", "started_at": "2026-11-07T02:00:00Z"}
    with pytest.raises(IntegrityError, match="failure"):
        gitcheck.required_checks_passed(_checks(ok, new_fail), REPO, COMMIT, ("checks",))
    with pytest.raises(IntegrityError, match="no check run"):
        gitcheck.required_checks_passed(_checks(ok), REPO, COMMIT, ("checks", "tests"))
    pending = {**ok, "status": "in_progress", "conclusion": ""}
    with pytest.raises(IntegrityError):
        gitcheck.required_checks_passed(_checks(pending), REPO, COMMIT, ("checks",))


def test_reviewed_notes_are_published_with_a_resumed_draft(tmp_path: Path) -> None:
    gh = FakeGitHub(assets={"a.dmg": b"dmg"}, tag_commit=COMMIT)
    notes = tmp_path / "reviewed.md"
    notes.write_text("## What's new\n\n- Keep toolbar icons readable when switching appearance.\n")
    assets = _assets(tmp_path)

    assert publish.publish(
        gh.runner(), REPO, TAG, COMMIT, assets, notes, dry_run=True, replace_draft_notes=True
    )["draft"]
    assert gh.mutations == []

    publish.publish(
        gh.runner(), REPO, TAG, COMMIT, assets, notes, dry_run=False, replace_draft_notes=True
    )
    assert gh.edit_args[gh.edit_args.index("--notes-file") + 1] == str(notes)
    assert gh.mutations == ["upload src.tar.gz", "undraft"]

    gh.mutations.clear()
    publish.publish(
        gh.runner(), REPO, TAG, COMMIT, assets, notes, dry_run=False, replace_draft_notes=True
    )
    assert gh.mutations == []
