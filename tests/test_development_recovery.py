from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path
from typing import Any, cast


def _catalog(root: Path) -> dict[str, Any]:
    return cast(
        dict[str, Any],
        json.loads((root / "docs/evidence/candidates/catalog.json").read_text()),
    )


def test_recovery_catalog_preserves_every_recorded_preparation(repo_root: Path) -> None:
    catalog = _catalog(repo_root)
    records = catalog["candidates"]
    assert len(records) == 93
    assert len({row["id"] for row in records}) == len(records)
    assert len([row for row in records if row["id"].startswith("legacy/")]) == 88
    for row in records:
        assert re.fullmatch(r"[0-9a-f]{40}", row["packaging_commit"])
        assert row["inputs"] in catalog["input_sets"]
        assert row["lock_hashes"].keys() == {"upstream.lock.json", "toolchain.lock.json"}
        for digest in row["lock_hashes"].values():
            assert re.fullmatch(r"[0-9a-f]{64}", digest)
        assert set(row["completed_build_stages"]) <= {"prepared", "built"}
        assert row["history_is_release_approval"] is False


def test_latest_candidate_retains_build_and_harness_identities(repo_root: Path) -> None:
    catalog = _catalog(repo_root)
    latest = next(row for row in catalog["candidates"] if row["id"] == "rights49/1.0.0-rc.6")
    assert latest["packaging_commit"] == "f17d7868bbff175dff56cfad9f1647fb5eacfb8f"
    assert latest["validation_harness_commit"] == "f2258245e09a443193bf78bd302146b8afa825dc"
    inputs = catalog["input_sets"][latest["inputs"]]
    source = next(row for row in inputs["sources"] if row["name"] == "skychart")
    assert source["commit"] == "f7f41543fa96ce95d0ac373141f5afc4d804072a"
    assert len(latest["native_checks"]) == 7
    assert all(row["result"] == "pass" for row in latest["native_checks"])
    assert latest["native_manual_tests_run"] is False
    assert latest["completed_build_stages"] == ["prepared", "built"]
    assert latest["artifact_hashes"]["sbom"] == (
        "d8ef17c5784af78e84a56dd4d3341bb89de9a340e636b520098a2502a5e7ca4d"
    )


ORIGINAL_C2_ENTRIES = "f8cfa0fc1592c0dc83993f742819f379994f8a39104cd833b34610738ce44f73"


def test_reconstructed_baseline_replaces_the_pin_only_from_identical_inputs(
    repo_root: Path,
) -> None:
    catalog = _catalog(repo_root)
    replacement = catalog["profile_baseline"]["replacement"]
    live_pin = json.loads((repo_root / "config/upstream-profile-baseline.json").read_text())
    assert live_pin["version"] == "4.3-5054-c2"
    assert replacement["entries_sha256"] == live_pin["entries_sha256"]
    assert replacement["exact_rebuild_verified"] is False
    assert replacement["reviewed_in"].startswith("https://github.com/pu-shd/navceleste/pull/")
    original = next(r for r in catalog["candidates"] if r["id"] == "legacy/4.3-5054-c2")
    assert replacement["packaging_commit"] == original["packaging_commit"]
    for key in ("build_input", "packaging_snapshot", "snapshot:lazarus", "snapshot:skychart"):
        assert replacement["input_hashes"][key] == original["artifact_hashes"][key]
    env = original["build_environment"]
    assert replacement["golden"] == env["boundary"]["vm"]["golden"]
    assert replacement["candidate"] == env["candidate"]
    assert replacement["fpc_sha256"] != env["toolchain"]["fpc_sha256"]


def test_recovery_keeps_missing_baseline_visible_instead_of_approving_new_bytes(
    repo_root: Path,
) -> None:
    catalog = _catalog(repo_root)
    baseline = catalog["profile_baseline"]
    live_pin = json.loads((repo_root / "config/upstream-profile-baseline.json").read_text())
    # The original local binary is gone; its pin stays recorded as history.
    assert baseline["entries_sha256"] == ORIGINAL_C2_ENTRIES
    assert live_pin["entries_sha256"] != ORIGINAL_C2_ENTRIES
    assert baseline["candidate_id"] == "legacy/4.3-5054-c2"
    assert baseline["exact_rebuild_verified"] is False
    assert baseline["replacement_requires_review"] is True
    assert baseline["binary_archived_remotely"] is False
    guide = (repo_root / "docs/development-recovery.md").read_text()
    assert "4.3-5054-c2" in guide
    assert "config/upstream-profile-baseline.json" in guide
    assert "./scripts/vm.sh provision --clean" in guide
    assert "--automated-only" in guide
    assert "docs/development-recovery.md" in (repo_root / "README.md").read_text()


def test_recovery_inputs_use_remote_or_tracked_sources(repo_root: Path) -> None:
    catalog = _catalog(repo_root)
    for group in catalog["input_sets"].values():
        assert group["sources"]
        for source in group["sources"]:
            assert re.fullmatch(r"[0-9a-f]{40}", source["commit"])
            assert source["recovery_url"].startswith("https://")
        for archive in group["archives"]:
            assert archive["url"].startswith("https://")
            assert re.fullmatch(r"[0-9a-f]{64}", archive["sha256"])
    audit = catalog["git_audit"]
    assert audit["missing_commits"] == []
    assert audit["packaging_ancestor_failures"] == []
    assert audit["source_ancestor_failures"] == []
    assert audit["unique_packaging_commits"] > 80
    assert audit["fresh_remote_clone"]["local_object_reuse"] is False
    assert audit["fresh_remote_clone"]["failures"] == []
    assert audit["fresh_remote_clone"]["commit_ancestry_checks"] == (
        audit["unique_packaging_commits"] + audit["unique_source_commits"]
    )


ARCHIVE_REPO = "https://github.com/pu-shd/navceleste-archive"


def test_upstream_4_3_5065_candidate_and_retained_archives_are_recorded(repo_root: Path) -> None:
    catalog = _catalog(repo_root)
    row = next(r for r in catalog["candidates"] if r["id"] == "upstream-4.3-5065/1.0.0-rc.7")
    assert row["version"] == "1.0.0-rc.7"
    assert row["packaging_commit"] == "2a02170b43ead921b9d65549a62fa61d33ab00b0"
    assert row["completed_build_stages"] == ["prepared", "built"]
    assert row["history_is_release_approval"] is False and row["provisional"] is True
    assert [c["result"] for c in row["native_checks"]] == ["pass"] * 7
    assert row["native_manual_tests_run"] is False
    inputs = catalog["input_sets"][row["inputs"]]
    assert (
        hashlib.sha256(json.dumps(inputs, sort_keys=True).encode()).hexdigest()[:16]
        == (row["inputs"])
    )
    source = next(s for s in inputs["sources"] if s["name"] == "skychart")
    assert source["commit"] == "22c3ea65006108d40dca365964f527316a5230c2"
    assert source["snapshot_sha256"] == row["artifact_hashes"]["snapshot:skychart"]
    for archive in (
        row["evidence_archive"],
        catalog["profile_baseline"]["replacement"]["archive"],
    ):
        assert archive["repository"] == ARCHIVE_REPO
        assert re.fullmatch(r"[0-9a-f]{64}", archive["sha256"])
        assert archive["path"].endswith(".tar.xz")
    assert catalog["profile_baseline"]["replacement"]["archive"]["path"] == (
        "profile-baseline-4.3-5054-c2.tar.xz"
    )
    guide = (repo_root / "docs/development-recovery.md").read_text()
    assert "pu-shd/navceleste-archive" in guide
