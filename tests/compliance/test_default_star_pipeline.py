# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import json
from pathlib import Path

import pytest

from tests.compliance.default_star_fixtures import inputs
from tools.data_pipeline.default_stars import prepare, read_inputs


def test_pinned_input_preparation_preserves_source_epoch_band_and_complete_identifiers(
    tmp_path: Path,
) -> None:
    inputs(tmp_path)
    bundle = read_inputs(tmp_path)
    assert len(bundle.gaia) == len(bundle.bright) == 1
    assert bundle.gaia[0].epoch == 2016 and bundle.bright[0].epoch == 2000
    assert bundle.gaia[0].band == "G" and bundle.bright[0].band == "V"
    assert set(bundle.identifiers) == {10, 20} and bundle.required_hr == frozenset({10, 20})
    target = tmp_path / "build/free-stars/input"
    result = prepare(tmp_path, target)
    assert result["result"] == "pass" and result["gaia_records"] == result["bright_records"] == 1
    assert "1234567890123456789" in (target / "gaia.txt").read_text()
    assert (target / "gaia-default/identifiers.tsv").read_bytes() == (
        tmp_path / "data/stars/identifiers.tsv"
    ).read_bytes()
    assert (target / "bright-stars/README.txt").read_bytes() == (
        tmp_path / "data/stars/README.txt"
    ).read_bytes()


@pytest.mark.parametrize(
    "mutation",
    [
        "tampered_gaia",
        "tampered_facts",
        "bad_count",
        "traversal",
        "symlink",
        "boolean_schema",
        "wrong_epoch",
        "unknown_identifier",
        "unmapped_required",
        "unsafe_output",
    ],
)
def test_invalid_inputs_fail_before_creating_converter_files(tmp_path: Path, mutation: str) -> None:
    doc = inputs(tmp_path)
    target = tmp_path / "build/free-stars/input"
    if mutation == "tampered_gaia":
        (tmp_path / doc["gaia"]["path"]).write_text("changed")
    elif mutation == "tampered_facts":
        (tmp_path / doc["bright"]["path"]).write_text("changed")
    elif mutation == "bad_count":
        doc["gaia"]["rows"] = 2
    elif mutation == "traversal":
        doc["gaia"]["path"] = "../outside.csv"
    elif mutation == "symlink":
        path = tmp_path / doc["gaia"]["path"]
        data = path.read_bytes()
        path.unlink()
        stored = tmp_path / "stored.csv"
        stored.write_bytes(data)
        path.symlink_to(stored)
    elif mutation == "boolean_schema":
        doc["schema_version"] = True
    elif mutation == "wrong_epoch":
        doc["gaia"]["epoch"] = 2000
    elif mutation in {"unknown_identifier", "unmapped_required"}:
        import hashlib

        path = tmp_path / doc["identifiers"]["path"]
        text = path.read_text()
        text = (
            text.replace("1234567890123456789", "2234567890123456789")
            if mutation == "unknown_identifier"
            else text.replace("HR20", "HR21")
        )
        path.write_text(text)
        doc["identifiers"]["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
        doc["identifiers"]["size"] = path.stat().st_size
    else:
        target = tmp_path / "outside-input"
    (tmp_path / "data/stars/default-inputs.json").write_text(json.dumps(doc))
    with pytest.raises(ValueError):
        prepare(tmp_path, target)
    assert not target.exists()
