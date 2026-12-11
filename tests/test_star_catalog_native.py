from __future__ import annotations

import json
from pathlib import Path

import pytest

from cartes.errors import IntegrityError
from cartes.star_catalog_native import validate_export
from tests.star_fixtures import APPLICATION, report


def evidence(root: Path) -> None:
    root.mkdir()
    (root / "report.json").write_text(json.dumps(report()))
    (root / "application-vectors.txt").write_text(APPLICATION)


def test_free_star_evidence_requires_complete_native_records_and_application_vectors(
    tmp_path: Path,
) -> None:
    root = tmp_path / "stars"
    evidence(root)
    summary = validate_export(root)
    assert summary["result"] == "pass" and summary["records"] == 62793
    assert summary["files"] == 107 and summary["identifiers"] == 2853
    assert summary["segments"] == 1432 and summary["mixed_epoch_segments"] == 238


@pytest.mark.parametrize(
    "mutation",
    [
        "missing",
        "silent",
        "count",
        "boolean",
        "manifest",
        "recipe",
        "epoch",
        "band",
        "position",
        "nan",
        "missing_vectors",
        "wrong_vectors",
        "old_vector_count",
        "extra_vectors",
        "symlink",
    ],
)
def test_free_star_evidence_fails_closed(tmp_path: Path, mutation: str) -> None:
    root = tmp_path / "stars"
    evidence(root)
    path = root / "report.json"
    doc = report()
    if mutation == "missing":
        path.unlink()
    elif mutation == "silent":
        path.write_text("")
    elif mutation == "count":
        doc["gaia"]["records"] -= 1
    elif mutation == "boolean":
        doc["files"] = True
    elif mutation == "manifest":
        doc["input_manifest_sha256"] = "f" * 64
    elif mutation == "recipe":
        doc["recipe_sha256"] = "f" * 64
    elif mutation == "epoch":
        doc["bright"]["epoch"] = 2016
    elif mutation == "band":
        doc["gaia"]["band"] = "V"
    elif mutation == "position":
        doc["gaia"]["max_encoded_position_error_deg"] = 1e-5
    elif mutation == "nan":
        doc["gaia"]["max_motion_error_arcsec_year"] = float("nan")
    elif mutation == "missing_vectors":
        (root / "application-vectors.txt").unlink()
    elif mutation == "wrong_vectors":
        (root / "application-vectors.txt").write_text(APPLICATION.replace("1432", "1431"))
    elif mutation == "old_vector_count":
        # Source without the shared-profile duplicate vector (skychart before 1.0.5).
        (root / "application-vectors.txt").write_text(
            APPLICATION.replace("PASS: 5 free-star", "PASS: 4 free-star")
        )
    elif mutation == "extra_vectors":
        (root / "application-vectors.txt").write_text(APPLICATION + "skipped check\n")
    else:
        original = tmp_path / "original.json"
        path.rename(original)
        path.symlink_to(original)
    if mutation not in {"missing", "silent", "symlink"}:
        path.write_text(json.dumps(doc))
    with pytest.raises(IntegrityError):
        validate_export(root)


def test_vm_build_cannot_export_a_candidate_without_free_star_evidence(
    tmp_path: Path, repo_root: Path
) -> None:
    import io
    import tarfile

    from tests.test_vm import _build, _build_world, _candidate_tar

    buffer = io.BytesIO()
    with (
        tarfile.open(fileobj=io.BytesIO(_candidate_tar())) as original,
        tarfile.open(fileobj=buffer, mode="w") as target,
    ):
        for member in original:
            if member.name.startswith("native-tests/stars/"):
                continue
            target.addfile(member, original.extractfile(member) if member.isfile() else None)
    world, _, _ = _build_world(tmp_path, candidate_tar=buffer.getvalue())
    with pytest.raises(IntegrityError, match="free-star"):
        _build(world, tmp_path, repo_root)
    assert not any(name.startswith("cartes-build-") for name in world.vms)


def test_vm_build_exports_verified_star_report_outside_the_candidate(
    tmp_path: Path, repo_root: Path
) -> None:
    from tests.test_vm import _build, _build_world

    world, _, _ = _build_world(tmp_path)
    result = _build(world, tmp_path, repo_root)
    assert result.native_star_report == tmp_path / "out/staged/native-tests/stars/report.json"
    assert validate_export(result.native_star_report.parent)["records"] == 62793
    assert any("build/free-stars/report.json" in " ".join(args) for args in world.remote)
