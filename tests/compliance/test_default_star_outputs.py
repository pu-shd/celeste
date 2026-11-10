# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

import pytest

from tests.compliance.default_star_fixtures import inputs
from tools.data_pipeline.default_stars import prepare, verify_outputs


def outputs(root: Path) -> tuple[Path, Path, Path, Path]:
    inputs(root)
    target = root / "build/free-stars/input"
    prepare(root, target)
    records = []
    for folder, stem, license_id in (
        ("gaia-default", "star", "CC-BY-SA-3.0-IGO"),
        ("bright-stars", "brgt", "LicenseRef-BSC5-Limited-Facts"),
    ):
        for suffix in [".hdr", ".ixr", *[f"{i:02}.dat" for i in range(1, 51)]]:
            path = target / folder / (stem + suffix)
            path.write_bytes(b"Owned synthetic converter fixture")
        for path in sorted((target / folder).iterdir()):
            row = {
                "path": "cat/" + folder + "/" + path.name,
                "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                "size": path.stat().st_size,
                "license": license_id,
            }
            if path.name in {"README.txt", "identifiers.tsv"}:
                row["license"] = "GPL-3.0-or-later"
                row["copy_input"] = "readme" if path.name == "README.txt" else "identifiers"
            records.append(row)
    manifest = root / "data/stars/default-inputs.json"
    recipe = {
        "schema_version": 1,
        "pipeline": "tools/data_pipeline/default_stars.py",
        "input_manifest": "data/stars/default-inputs.json",
        "input_manifest_sha256": hashlib.sha256(manifest.read_bytes()).hexdigest(),
        "gaia_records": 1,
        "bright_records": 1,
        "identifier_records": 2,
        "files": records,
    }
    (root / "data/stars/catalogs.json").write_text(json.dumps(recipe))
    gaia, bright, lookup = [
        target / name for name in ("gaia-reader.tsv", "bright-reader.tsv", "lookup.txt")
    ]
    gaia.write_text(
        "STAR\tGaia DR3 1234567890123456789\t10\t20\t5\t0\t0\t0\t99\t99\tNO_PARALLAX NO_BP NO_RP\n"
        "PASS: native free star records=1\n"
    )
    bright.write_text(
        "STAR\tHR 20\t20\t30\t4\t0\t0\t0\t99\t99\town synthetic star NO_PARALLAX NO_BP NO_RP\n"
        "PASS: native free star records=1\n"
    )
    lookup.write_text(
        "PASS: native free-star HR lookups=2\n"
        "PASS: 3 separate endpoint epoch vectors\n"
        "PASS: 5 unknown-observation flag vectors\n"
        "PASS: 6 rejected identifier metadata fixtures\n"
    )
    return target, gaia, bright, lookup


def test_every_generated_file_and_native_observation_is_verified(tmp_path: Path) -> None:
    target, gaia, bright, lookup = outputs(tmp_path)
    report = verify_outputs(tmp_path, target, gaia, bright, lookup)
    assert report["result"] == "pass" and report["files"] == 107
    assert report["gaia"]["records"] == report["bright"]["records"] == 1
    assert report["identifier_records"] == 2


@pytest.mark.parametrize(
    "mutation",
    [
        "extra",
        "missing",
        "changed",
        "executable",
        "symlink",
        "silent_reader",
        "wrong_reader",
        "silent_lookup",
        "wrong_lookup",
        "recipe_extra",
        "recipe_hash",
        "wrong_license",
    ],
)
def test_generated_output_gate_fails_closed(tmp_path: Path, mutation: str) -> None:
    target, gaia, bright, lookup = outputs(tmp_path)
    path = target / "gaia-default/star01.dat"
    recipe_path = tmp_path / "data/stars/catalogs.json"
    recipe = json.loads(recipe_path.read_text())
    if mutation == "extra":
        (target / "gaia-default/hip_main.dat").write_bytes(b"not authorized")
    elif mutation == "missing":
        path.unlink()
    elif mutation == "changed":
        path.write_bytes(b"changed")
    elif mutation == "executable":
        path.chmod(0o755)
    elif mutation == "symlink":
        path.unlink()
        path.symlink_to(target / "gaia-default/star02.dat")
    elif mutation == "silent_reader":
        gaia.write_text("")
    elif mutation == "wrong_reader":
        bright.write_text(bright.read_text().replace("\t4\t", "\t5\t"))
    elif mutation == "silent_lookup":
        lookup.write_text("")
    elif mutation == "wrong_lookup":
        lookup.write_text(lookup.read_text().replace("lookups=2", "lookups=1"))
    elif mutation == "recipe_extra":
        recipe["files"].append({**recipe["files"][0], "path": "cat/gaia-default/unexpected.dat"})
    elif mutation == "recipe_hash":
        recipe["input_manifest_sha256"] = "f" * 64
    else:
        recipe["files"][0]["license"] = "NOASSERTION"
    recipe_path.write_text(json.dumps(recipe))
    with pytest.raises(ValueError):
        verify_outputs(tmp_path, target, gaia, bright, lookup)


def test_install_copies_only_verified_catalogs_and_is_safe_to_repeat(tmp_path: Path) -> None:
    from tools.data_pipeline.default_stars import install_generated

    target, gaia, bright, lookup = outputs(tmp_path)
    result = install_generated(tmp_path, target, gaia, bright, lookup)
    installed = tmp_path / "tools/cat"
    assert result["files"] == 107
    assert len([p for p in installed.rglob("*") if p.is_file()]) == 107
    assert not list(installed.rglob("*.prj")) and not list(installed.rglob("*reader*"))
    assert install_generated(tmp_path, target, gaia, bright, lookup)["result"] == "pass"
    (installed / "gaia-default/star01.dat").write_bytes(b"unrelated existing data")
    with pytest.raises(ValueError):
        install_generated(tmp_path, target, gaia, bright, lookup)
    assert (installed / "gaia-default/star01.dat").read_bytes() == b"unrelated existing data"
