from __future__ import annotations

import json
from pathlib import Path

import pytest

from cartes import locks, stages
from cartes.errors import ConfigError, IntegrityError, StateError
from cartes.state import StateStore
from tests.fakes import FakeRunner


def _ctx(repo: Path, tmp: Path, version: str | None = None) -> stages.Context:
    env = {"CARTES_STATE_ROOT": str(tmp / "state"), "CARTES_SIGN_ROOT": str(tmp / "sign")}
    release = version if version is not None else locks.load_upstream(repo).upstream_version + "-c1"
    return stages.Context(repo, FakeRunner(), env, release)


def _set_toolchain_status(repo: Path, status: str) -> None:
    lock = repo / "toolchain.lock.json"
    doc = json.loads(lock.read_text())
    doc["status"] = status
    lock.write_text(json.dumps(doc))


def test_release_requires_verified_toolchain(repo_copy: Path, tmp_path: Path) -> None:
    _set_toolchain_status(repo_copy, "provisional")
    with pytest.raises(IntegrityError, match="provisional"):
        stages.prepare(_ctx(repo_copy, tmp_path), provisional=False)
    # once verified, a release build moves on to the CI gate (which needs its settings)
    _set_toolchain_status(repo_copy, "verified")
    with pytest.raises(ConfigError, match="CARTES_REQUIRED_CHECKS"):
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


def test_publish_dry_run_rejects_empty_reviewed_notes(repo_copy: Path, tmp_path: Path) -> None:
    ctx = _ctx(repo_copy, tmp_path)
    notes = tmp_path / "notes.md"
    notes.write_text(" \n")
    with pytest.raises(ConfigError, match="release notes are empty"):
        stages.publish_stage(ctx, dry_run=True, notes_file=notes)
    assert not ctx.work().exists()


# ------------------------------------------------------------------ notarize stage

IDENT = "A" * 40
TEAM = "ABCDE12345"
MACHO = b"\xcf\xfa\xed\xfe" + b"\0" * 28


class FakeApple:
    """ditto, hdiutil, codesign, stapler and notarytool for the notarize stage."""

    def __init__(self) -> None:
        self.submitted: list[str] = []

    def runner(self) -> FakeRunner:
        return (
            FakeRunner()
            .on("/usr/bin/ditto", fn=self.ditto)
            .on("/usr/bin/hdiutil", "create", fn=self.hdiutil)
            .on("/usr/bin/codesign", "--force")
            .on("/usr/bin/codesign", "--verify")
            .on(
                "/usr/bin/codesign",
                "-dvv",
                err=f"Authority=Developer ID Application: X ({TEAM})\n"
                f"TeamIdentifier={TEAM}\nTimestamp=now\n",
            )
            .on("/usr/bin/xcrun", "stapler", "staple")
            .on("/usr/bin/xcrun", "stapler", "validate", out="The validate action worked!")
            .on("/usr/bin/xcrun", "notarytool", "submit", fn=self.submit)
            .on("/usr/bin/xcrun", "notarytool", "wait")
            .on("/usr/bin/xcrun", "notarytool", "info", out=json.dumps({"status": "Accepted"}))
            .on("/usr/bin/xcrun", "notarytool", "log", fn=self.log)
        )

    @staticmethod
    def _tree_bytes(root: Path) -> bytes:
        return b"".join(p.read_bytes() for p in sorted(root.rglob("*")) if p.is_file())

    def ditto(self, argv: list[str]) -> tuple[int, str, str]:
        import shutil

        if "-c" in argv:  # notarization zip of a tree
            Path(argv[-1]).write_bytes(b"zip:" + self._tree_bytes(Path(argv[-2])))
        else:
            shutil.copytree(argv[-2], argv[-1])
        return 0, "", ""

    def hdiutil(self, argv: list[str]) -> tuple[int, str, str]:
        src = Path(argv[argv.index("-srcfolder") + 1])
        Path(argv[-1]).write_bytes(b"dmg:" + self._tree_bytes(src))
        return 0, "", ""

    def submit(self, argv: list[str]) -> tuple[int, str, str]:
        self.submitted.append(argv[argv.index("submit") + 1])
        return 0, json.dumps({"id": f"sub-{len(self.submitted)}"}), ""

    def log(self, argv: list[str]) -> tuple[int, str, str]:
        Path(argv[-1]).write_text(json.dumps({"status": "Accepted", "sha256": None}))
        return 0, "", ""


def _sign_state(ctx: stages.Context, tmp: Path, payload: bytes) -> Path:
    from cartes import inventory

    signed = tmp / f"signed-{payload.decode()}" / "Cartes du Ciel"
    exe = signed / "skychart.app" / "Contents" / "MacOS" / "skychart"
    exe.parent.mkdir(parents=True)
    exe.write_bytes(MACHO + payload)
    manifest = tmp / f"signed-manifest-{payload.decode()}.json"
    inventory.write_manifest(signed, inventory.scan(signed), manifest, {"kind": "signed"})
    with StateStore(ctx.state_root, ctx.version, "arm64").open(create=True) as st:
        if not st.completed("tested"):
            dummy = tmp / "dummy"
            dummy.write_text("x")
            for stage in ("prepared", "built", "tested"):
                st.complete(stage, {"x": dummy}, {"provisional": True})
        st.begin("signed")
        st.complete(
            "signed", {"manifest": manifest}, {"identity_sha1": IDENT, "signed_dir": str(signed)}
        )
    return signed


def test_notarize_uses_the_current_signed_build_after_a_rebuild(
    repo_copy: Path, tmp_path: Path
) -> None:
    env = {
        "CARTES_STATE_ROOT": str(tmp_path / "state"),
        "CARTES_SIGN_ROOT": str(tmp_path / "sign"),
        "CARTES_SIGN_IDENTITY": IDENT,
        "CARTES_TEAM_ID": TEAM,
        "CARTES_NOTARY_PROFILE": "notary",
    }
    apple = FakeApple()
    ctx = stages.Context(repo_copy, apple.runner(), env, "4.3-5054-c1")
    _sign_state(ctx, tmp_path, b"v1")
    stages.notarize_stage(ctx, dry_run=False)
    assert len(apple.submitted) == 2  # app zip + DMG
    # rebuild and re-sign with different bytes, then notarize again
    _sign_state(ctx, tmp_path, b"v2")
    ctx2 = stages.Context(repo_copy, apple.runner(), env, "4.3-5054-c1")
    data = stages.notarize_stage(ctx2, dry_run=False)
    assert len(apple.submitted) == 4, "the new build must be submitted, not the old one resumed"
    stapled = Path(data["stapled_dir"]) / "skychart.app" / "Contents" / "MacOS" / "skychart"
    assert stapled.read_bytes() == MACHO + b"v2"


def test_notarize_refuses_a_workspace_with_different_code(repo_copy: Path, tmp_path: Path) -> None:
    env = {
        "CARTES_STATE_ROOT": str(tmp_path / "state"),
        "CARTES_SIGN_ROOT": str(tmp_path / "sign"),
        "CARTES_SIGN_IDENTITY": IDENT,
        "CARTES_TEAM_ID": TEAM,
        "CARTES_NOTARY_PROFILE": "notary",
    }
    apple = FakeApple()
    ctx = stages.Context(repo_copy, apple.runner(), env, "4.3-5054-c1")
    _sign_state(ctx, tmp_path, b"v1")
    data = stages.notarize_stage(ctx, dry_run=False)
    exe = Path(data["stapled_dir"]) / "skychart.app" / "Contents" / "MacOS" / "skychart"
    exe.write_bytes(MACHO + b"tampered")
    with StateStore(ctx.state_root, ctx.version, "arm64").open() as st:
        st.scratch()["notary"] = {"app": {"sha256": "0" * 64, "id": "x"}}  # pretend in flight
        st.save()
    with pytest.raises(IntegrityError, match="does not contain the signed build"):
        stages.notarize_stage(
            stages.Context(repo_copy, apple.runner(), env, "4.3-5054-c1"), dry_run=False
        )


def _publishable_state(repo: Path, tmp: Path) -> stages.Context:
    env = {
        "CARTES_STATE_ROOT": str(tmp / "state"),
        "CARTES_SIGN_ROOT": str(tmp / "sign"),
        "CARTES_GITHUB_REPO": "pu-shd/cartes",
        "CARTES_REQUIRED_CHECKS": "x",
    }
    ctx = stages.Context(repo, FakeRunner(), env, "4.3-5054-c1")
    artifact = tmp / "a"
    artifact.write_text("x")
    with StateStore(ctx.state_root, ctx.version, "arm64").open(create=True) as st:
        for s in ("prepared", "built", "tested", "signed", "notarized", "verified"):
            data = {"provisional": False, "toolchain_status": "verified"}
            st.complete(s, {"a": artifact}, data if s == "prepared" else {})
    return ctx


def test_publish_refuses_while_license_review_is_open(repo_copy: Path, tmp_path: Path) -> None:
    ctx = _publishable_state(repo_copy, tmp_path)
    lock = repo_copy / "upstream.lock.json"
    doc = json.loads(lock.read_text())
    original_status = doc["license_review"][0]["status"]
    doc["license_review"][0]["status"] = "open"
    lock.write_text(json.dumps(doc))
    with pytest.raises(StateError, match=r"license review.*open"):
        stages.publish_stage(ctx, dry_run=True)
    doc["license_review"][0]["status"] = original_status
    for item in doc["license_review"]:
        if item["status"] == "open":
            item["status"] = "approved"
    doc["vendored_binaries"].append(
        {
            "source": "skychart",
            "path": "test-only.tgz",
            "sha256": "a" * 64,
            "arch": "arm64",
            "contents": "inert test-only fixture",
            "license": "GPL-2.0-or-later",
            "corresponding_source": "UNRESOLVED: synthetic test source",
        }
    )
    lock.write_text(json.dumps(doc))
    with pytest.raises(StateError, match="UNRESOLVED"):
        stages.publish_stage(ctx, dry_run=True)
