from __future__ import annotations

from pathlib import Path

import pytest

from cartes import stages
from cartes.errors import ConfigError, IntegrityError, StateError
from cartes.state import StateStore
from tests.fakes import FakeRunner


def _ctx(repo: Path, tmp: Path, version: str = "4.3-5054-c1") -> stages.Context:
    env = {"CARTES_STATE_ROOT": str(tmp / "state"), "CARTES_SIGN_ROOT": str(tmp / "sign")}
    return stages.Context(repo, FakeRunner(), env, version)


def test_release_requires_verified_toolchain(repo_copy: Path, tmp_path: Path) -> None:
    with pytest.raises(IntegrityError, match="provisional"):
        stages.prepare(_ctx(repo_copy, tmp_path), provisional=False)


def test_version_must_match_locked_upstream(repo_copy: Path, tmp_path: Path) -> None:
    with pytest.raises(ConfigError, match="does not match locked upstream"):
        stages.prepare(_ctx(repo_copy, tmp_path, "4.3-5052-c1"), provisional=True)


def test_provisional_build_cannot_be_published(repo_copy: Path, tmp_path: Path) -> None:
    ctx = _ctx(repo_copy, tmp_path)
    store = StateStore(ctx.state_root, ctx.version, "arm64")
    artifact = tmp_path / "a"
    artifact.write_text("x")
    with store.open(create=True) as st:
        for s in ("prepared", "built", "tested", "signed", "notarized", "verified"):
            data = {"provisional": True, "toolchain_status": "provisional"}
            st.complete(s, {"a": artifact}, data if s == "prepared" else {})
    env = {**ctx.env, "CARTES_GITHUB_REPO": "pu-shd/cartes", "CARTES_REQUIRED_CHECKS": "x"}
    ctx2 = stages.Context(repo_copy, FakeRunner(), env, ctx.version)
    with pytest.raises(StateError, match="provisional builds cannot be published"):
        stages.publish_stage(ctx2, dry_run=True)


def test_publish_requires_all_prior_stages(repo_copy: Path, tmp_path: Path) -> None:
    ctx = _ctx(repo_copy, tmp_path)
    env = {**ctx.env, "CARTES_GITHUB_REPO": "pu-shd/cartes", "CARTES_REQUIRED_CHECKS": "x"}
    store = StateStore(ctx.state_root, ctx.version, "arm64")
    with store.open(create=True) as st:
        st.save()
    with pytest.raises(StateError, match="has not completed"):
        stages.publish_stage(
            stages.Context(repo_copy, FakeRunner(), env, ctx.version), dry_run=True
        )
