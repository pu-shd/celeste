# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path
from typing import Any

import pytest

from tests.compliance.test_default_star_outputs import outputs
from tools.compliance.data_provenance import (
    inventory,
    limited_star_facts,
    source_identity,
    validated_star_recipe,
)


def row(root: Path) -> dict[str, object]:
    recipe = root / "data/stars/catalogs.json"
    doc = json.loads(recipe.read_text())
    record = next(
        record for record in doc["files"] if record["path"] == "cat/gaia-default/star.hdr"
    )
    return {
        **record,
        "source_path": "tools/" + record["path"],
        "generation_recipe": "data/stars/catalogs.json",
        "generation_recipe_sha256": hashlib.sha256(recipe.read_bytes()).hexdigest(),
        "generation_member": record["path"],
    }


def test_generated_identity_is_bound_to_the_complete_recipe_and_inputs(tmp_path: Path) -> None:
    outputs(tmp_path)
    record = row(tmp_path)
    validated = validated_star_recipe(tmp_path, [record])
    assert len(validated) == 107
    assert source_identity(tmp_path, record, star_records=validated) == (
        record["sha256"],
        record["size"],
    )
    (tmp_path / "data/sources/gaia-dr3-g8.csv").write_text("changed")
    with pytest.raises(ValueError):
        validated_star_recipe(tmp_path, [record])


@pytest.mark.parametrize(
    "mutation", ["path", "member", "recipe_hash", "output_hash", "present_changed"]
)
def test_generated_identity_cannot_waive_unrelated_missing_or_changed_inputs(
    tmp_path: Path, mutation: str
) -> None:
    outputs(tmp_path)
    record = row(tmp_path)
    if mutation == "path":
        record["source_path"] = "tools/cat/unrelated.dat"
    elif mutation == "member":
        record["generation_member"] = "cat/gaia-default/unlisted.dat"
    elif mutation == "recipe_hash":
        record["generation_recipe_sha256"] = "f" * 64
    elif mutation == "output_hash":
        record["sha256"] = "f" * 64
    else:
        path = tmp_path / "tools/cat/gaia-default/star.hdr"
        path.parent.mkdir(parents=True)
        path.write_bytes(b"changed generated output")
    with pytest.raises(ValueError):
        source_identity(tmp_path, record)


def test_only_the_two_declared_generated_directories_are_inventory_placeholders(
    tmp_path: Path,
) -> None:
    outputs(tmp_path)
    records = validated_star_recipe(tmp_path, [row(tmp_path)])
    (tmp_path / "tools/data.lst").write_text("")
    (tmp_path / "tools/cat.lst").write_text(
        "cat\ncat/gaia-default\ncat/bright-stars\n" + "\n".join(records) + "\n"
    )
    sources: dict[str, Any] = {
        "schema_version": 1,
        "generated": list(records),
        "generated_directories": ["cat/gaia-default", "cat/bright-stars"],
        "archives": [],
        "native_paths": [],
    }
    assert inventory(tmp_path, sources) == set(records)
    sources["generated_directories"].append("cat/unrelated")
    with pytest.raises(ValueError):
        inventory(tmp_path, sources)


def test_limited_fact_license_is_not_a_blanket_approval(tmp_path: Path) -> None:
    outputs(tmp_path)
    record = row(tmp_path)
    records = validated_star_recipe(tmp_path, [record])
    record.update(
        path="cat/bright-stars/brgt.hdr", license="LicenseRef-BSC5-Limited-Facts", review="approved"
    )
    assert limited_star_facts(tmp_path, record, records) is False


def test_reviewed_limited_fact_grant_is_bound_to_selected_input_and_exact_outputs() -> None:
    root = Path(__file__).resolve().parents[2]
    recipe = root / "data/stars/catalogs.json"
    records = validated_star_recipe(root, [{"generation_recipe": "data/stars/catalogs.json"}])
    record = {
        **records["cat/bright-stars/brgt.hdr"],
        "review": "approved",
        "source_path": "tools/cat/bright-stars/brgt.hdr",
        "generation_recipe": "data/stars/catalogs.json",
        "generation_recipe_sha256": hashlib.sha256(recipe.read_bytes()).hexdigest(),
        "generation_member": "cat/bright-stars/brgt.hdr",
        "evidence": "LICENSES/LicenseRef-BSC5-Limited-Facts.txt",
    }
    assert limited_star_facts(root, record, records) is True
    assert limited_star_facts(root, {**record, "path": "cat/unrelated.dat"}, records) is False
    assert limited_star_facts(root, {**record, "sha256": "f" * 64}, records) is False
