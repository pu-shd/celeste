# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import json
from dataclasses import asdict
from pathlib import Path

import pytest

from tools.data_pipeline.free_stars import Star
from tools.data_pipeline.selected_bright_facts import read_selected_facts


def record() -> dict[str, object]:
    star = Star("bsc5", "2491", 101.2871, -16.7161, 2000, -553, -1205, -1.46, "V", name="9Alp CMa")
    return {"schema_version": 1, "source_input_sha256": "a" * 64, "stars": [asdict(star)]}


def test_selected_facts_preserve_only_the_approved_pre_hipparcos_observations(
    tmp_path: Path,
) -> None:
    path = tmp_path / "facts.json"
    path.write_text(json.dumps(record()))
    stars = read_selected_facts(path, approved_ids={2491}, source_sha256="a" * 64)
    assert len(stars) == 1 and stars[0].identifier == "2491"
    assert stars[0].source == "bsc5" and stars[0].epoch == 2000 and stars[0].band == "V"
    assert stars[0].parallax is stars[0].bp is stars[0].rp is None


@pytest.mark.parametrize(
    "mutation",
    [
        "boolean_schema",
        "wrong_source",
        "extra",
        "empty",
        "duplicate",
        "id",
        "band",
        "epoch",
        "nonfinite",
        "boolean",
        "too_faint",
        "unapproved",
        "invented_parallax",
        "partial_motion",
        "control_name",
        "symlink",
    ],
)
def test_selected_facts_reject_unapproved_or_changed_observations(
    tmp_path: Path, mutation: str
) -> None:
    doc = record()
    rows = doc["stars"]
    assert isinstance(rows, list)
    star = rows[0]
    ids = {2491}
    if mutation == "boolean_schema":
        doc["schema_version"] = True
    elif mutation == "wrong_source":
        doc["source_input_sha256"] = "b" * 64
    elif mutation == "extra":
        star["hipparcos"] = "not an allowed field"
    elif mutation == "empty":
        doc["stars"] = []
    elif mutation == "duplicate":
        rows.append(dict(star))
    elif mutation == "id":
        star["identifier"] = "2492"
    elif mutation == "band":
        star["band"] = "G"
    elif mutation == "epoch":
        star["epoch"] = 2016
    elif mutation == "nonfinite":
        star["ra"] = float("nan")
    elif mutation == "boolean":
        star["ra"] = True
    elif mutation == "too_faint":
        star["magnitude"] = 7
    elif mutation == "unapproved":
        ids = {2492}
    elif mutation == "invented_parallax":
        star["parallax"] = 1
    elif mutation == "partial_motion":
        star["pmra"] = None
    elif mutation == "control_name":
        star["name"] = "injected\ntext"
    path = tmp_path / "facts.json"
    path.write_text(json.dumps(doc))
    if mutation == "symlink":
        linked = tmp_path / "linked.json"
        linked.symlink_to(path)
        path = linked
    with pytest.raises(ValueError):
        read_selected_facts(path, approved_ids=ids, source_sha256="a" * 64)
