# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
from pathlib import Path
from typing import Any

import pytest

from tools.compliance.data_provenance import check


def fixture(root: Path) -> tuple[dict[str, Any], dict[str, str], set[str]]:
    data = root / "tools/data/example.txt"
    data.parent.mkdir(parents=True)
    data.write_bytes(b"original dataset\n")
    (root / "tools/dir.lst").write_text("")
    pipeline = root / "tools/data-pipeline/import_data.py"
    pipeline.parent.mkdir(parents=True)
    pipeline.write_text("# inert unit-test fixture; never executed\n")
    digest = hashlib.sha256(data.read_bytes()).hexdigest()
    record: dict[str, Any] = {
        "path": "data/example.txt",
        "source_path": "tools/data/example.txt",
        "sha256": digest,
        "size": data.stat().st_size,
        "license": "NOASSERTION",
        "origin": "https://example.test/original-dataset",
        "pipeline": "tools/data-pipeline/import_data.py",
        "review": "pending",
    }
    return {"schema_version": 1, "files": [record]}, {record["path"]: digest}, {record["path"]}


def test_frozen_pending_is_explicit_and_never_release_approved(tmp_path: Path) -> None:
    manifest, pending, expected = fixture(tmp_path)
    result = check(tmp_path, manifest, pending, expected=expected, baseline=pending)
    assert result["result"] == "pass-with-known-pending"
    assert result["files"] == 1 and result["pending"] == ["data/example.txt"]
    assert result["errors"] == [] and result["release_approved"] is False
    strict = check(tmp_path, manifest, pending, expected=expected, require_approved=True)
    assert strict["result"] == "fail" and strict["errors"]


@pytest.mark.parametrize(
    "change",
    [
        "missing",
        "duplicate",
        "empty",
        "hash",
        "source_missing",
        "pipeline_missing",
        "unsafe_path",
        "unsafe_origin",
        "unreviewed_license",
    ],
)
def test_data_gate_rejects_missing_changed_or_unsafe_evidence(tmp_path: Path, change: str) -> None:
    manifest, pending, expected = fixture(tmp_path)
    row = manifest["files"][0]
    if change == "missing":
        manifest["files"] = []
    elif change == "duplicate":
        manifest["files"].append(dict(row))
    elif change == "empty":
        expected = set()
    elif change == "hash":
        row["sha256"] = "0" * 64
    elif change == "source_missing":
        (tmp_path / row["source_path"]).unlink()
    elif change == "pipeline_missing":
        (tmp_path / row["pipeline"]).unlink()
    elif change == "unsafe_path":
        row["path"] = "../outside"
    elif change == "unsafe_origin":
        row["origin"] = "https://token:credential@example.test/private"
    elif change == "unreviewed_license":
        row.update(license="LicenseRef-Invented", review="approved")
    result = check(tmp_path, manifest, pending, expected=expected)
    assert result["result"] == "fail" and result["errors"]


def test_new_pending_or_rehashed_pending_is_forbidden(tmp_path: Path) -> None:
    manifest, pending, expected = fixture(tmp_path)
    result = check(tmp_path, manifest, pending, expected=expected, baseline={})
    assert result["result"] == "fail"
    source = tmp_path / manifest["files"][0]["source_path"]
    source.write_bytes(b"different dataset\n")
    changed = hashlib.sha256(source.read_bytes()).hexdigest()
    manifest["files"][0].update(sha256=changed, size=source.stat().st_size)
    result = check(
        tmp_path, manifest, {"data/example.txt": changed}, expected=expected, baseline=pending
    )
    assert result["result"] == "fail" and result["errors"]


def test_unlisted_shipped_file_and_stale_pending_entry_fail(tmp_path: Path) -> None:
    manifest, pending, expected = fixture(tmp_path)
    result = check(tmp_path, manifest, pending, expected=expected | {"data/unlisted.txt"})
    assert result["result"] == "fail"
    result = check(tmp_path, manifest, {**pending, "data/stale.txt": "0" * 64}, expected=expected)
    assert result["result"] == "fail"


def test_installed_tree_must_match_every_data_path_and_checksum(tmp_path: Path) -> None:
    manifest, pending, expected = fixture(tmp_path)
    installed = tmp_path / "installed"
    path = installed / "data/example.txt"
    path.parent.mkdir(parents=True)
    path.write_bytes(b"original dataset\n")
    result = check(tmp_path, manifest, pending, expected=expected, installed=installed)
    assert not result["errors"]
    path.write_bytes(b"corrupt installation\n")
    result = check(tmp_path, manifest, pending, expected=expected, installed=installed)
    assert result["result"] == "fail" and result["errors"]


def test_installed_tree_rejects_unlisted_files(tmp_path: Path) -> None:
    manifest, pending, expected = fixture(tmp_path)
    installed = tmp_path / "installed"
    target = installed / "data/example.txt"
    target.parent.mkdir(parents=True)
    target.write_bytes(b"original dataset\n")
    (target.parent / "surprise.txt").write_bytes(b"unlisted\n")
    result = check(tmp_path, manifest, pending, expected=expected, installed=installed)
    assert result["result"] == "fail" and any("unlisted installed" in e for e in result["errors"])


@pytest.mark.parametrize(
    "source", [".env", "tools/../.env", "/tmp/data", "tools/data//example.txt"]
)
def test_source_paths_reject_non_data_inputs_before_opening(tmp_path: Path, source: str) -> None:
    manifest, pending, expected = fixture(tmp_path)
    row = manifest["files"][0]
    row["source_path"] = source
    row["generation_recipe"] = "tools/data-pipeline/missing.json"
    result = check(tmp_path, manifest, pending, expected=expected)
    assert result["result"] == "fail" and any("source path" in e for e in result["errors"])


def test_real_installer_inventory_rejects_unaccounted_missing_inputs(tmp_path: Path) -> None:
    from tools.compliance.data_provenance import inventory

    (tmp_path / "tools").mkdir()
    (tmp_path / "tools/data.lst").write_text("data/new.txt\n")
    (tmp_path / "tools/cat.lst").write_text("cat/new.dat\n")
    with pytest.raises(ValueError, match="missing installer source"):
        inventory(
            tmp_path, {"schema_version": 1, "generated": [], "archives": [], "native_paths": []}
        )


def test_real_data_inventory_passes_the_strict_release_check() -> None:
    import json

    from tools.compliance.data_provenance import inventory

    root = Path(__file__).resolve().parents[2]
    manifest = json.loads((root / "data/PROVENANCE.json").read_text())
    pending = json.loads((root / "data/known-pending.json").read_text())
    sources = json.loads((root / "data/install-sources.json").read_text())
    assert pending == {}
    result = check(
        root, manifest, pending, expected=inventory(root, sources), require_approved=True
    )
    assert not result["errors"], result["errors"]
    assert result["files"] > 1000
    assert result["release_approved"] is True
    assert result["pending"] == []


def test_macos_data_installer_never_downloads_and_fails_closed() -> None:
    root = Path(__file__).resolve().parents[2]
    script = (root / "tools/install_data_darwin.sh").read_text()
    assert "set -euo pipefail" in script
    assert "curl" not in script
    assert "tools.data_pipeline.import_data" in script


def test_data_pipeline_copies_verified_bytes_and_stops_before_partial_install(
    tmp_path: Path,
) -> None:
    from tools.data_pipeline.import_data import install

    manifest, _pending, _expected = fixture(tmp_path)
    (tmp_path / "tools/data.lst").write_text("data/example.txt\n")
    (tmp_path / "tools/cat.lst").write_text("")
    sources = {"schema_version": 1, "generated": [], "archives": [], "native_paths": []}
    target = tmp_path / "output"
    assert install(tmp_path, target, manifest, sources) == 1
    assert (target / "data/example.txt").read_bytes() == b"original dataset\n"
    assert (target / "data/example.txt").stat().st_mode & 0o777 == 0o644
    (tmp_path / "tools/data/example.txt").write_bytes(b"changed upstream\n")
    untouched = tmp_path / "untouched"
    with pytest.raises(ValueError, match="checksum differs"):
        install(tmp_path, untouched, manifest, sources)
    assert not untouched.exists()


def test_native_exclusion_requires_arm64_cpu_type(tmp_path: Path) -> None:
    manifest, pending, expected = fixture(tmp_path)
    installed = tmp_path / "installed"
    folder = installed / "data"
    folder.mkdir(parents=True)
    (folder / "example.txt").write_bytes(b"original dataset\n")
    (folder / "native").write_bytes(bytes.fromhex("cffaedfe07000001"))
    result = check(
        tmp_path,
        manifest,
        pending,
        expected=expected,
        installed=installed,
        native_paths=frozenset({"data/native"}),
    )
    assert result["result"] == "fail" and result["errors"]


def test_importer_preserves_empty_declared_directories(tmp_path: Path) -> None:
    from tools.data_pipeline.import_data import install

    manifest, _pending, _expected = fixture(tmp_path)
    (tmp_path / "tools/data.lst").write_text("data/example.txt\n")
    (tmp_path / "tools/cat.lst").write_text("")
    (tmp_path / "tools/dir.lst").write_text("\ndata/script\ncat\n")
    target = tmp_path / "output"
    sources = {"schema_version": 1, "generated": [], "archives": [], "native_paths": []}
    install(tmp_path, target, manifest, sources)
    assert (target / "data/script").is_dir()
    assert (target / "cat").is_dir()


def test_prepared_native_data_uses_the_individually_pinned_svn_member(tmp_path: Path) -> None:
    import json

    from tools.compliance.data_provenance import source_identity

    manifest, _pending, _expected = fixture(tmp_path)
    row = manifest["files"][0]
    recipe = tmp_path / "data/native/xplanet.json"
    recipe.parent.mkdir(parents=True)
    recipe.write_text(
        json.dumps(
            {"files": [{"path": "xplanet/rgb.txt", "sha256": row["sha256"], "size": row["size"]}]}
        )
    )
    row.update(
        source_path="native-sources/xplanet/xplanet-r224/xplanet/rgb.txt",
        generation_recipe="data/native/xplanet.json",
        generation_recipe_sha256=hashlib.sha256(recipe.read_bytes()).hexdigest(),
        generation_member="xplanet/rgb.txt",
    )
    assert source_identity(tmp_path, row) == (row["sha256"], row["size"])
    row["generation_member"] = "unlisted"
    with pytest.raises(ValueError):
        source_identity(tmp_path, row)


def test_generation_recipe_is_limited_to_reviewed_data_metadata(tmp_path: Path) -> None:
    import json

    from tools.compliance.data_provenance import source_identity

    manifest, _pending, _expected = fixture(tmp_path)
    row = manifest["files"][0]
    (tmp_path / row["source_path"]).unlink()
    recipe = tmp_path / "private.json"
    recipe.write_text(json.dumps({"sha256": row["sha256"]}))
    row.update(
        generation_recipe="private.json",
        generation_recipe_sha256=hashlib.sha256(recipe.read_bytes()).hexdigest(),
    )
    with pytest.raises(ValueError, match="recipe path"):
        source_identity(tmp_path, row)
