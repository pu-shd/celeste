# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

from tools.data_pipeline.common_names import OUTPUT, build

ROOT = Path(__file__).resolve().parents[2]


def test_default_object_names_use_reviewed_sources() -> None:
    rows = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    names = {row["path"]: row for row in rows if row["path"].startswith("data/common_names/")}
    assert set(names) == {"data/common_names/StarsNames.txt", "data/common_names/NebulaNames.txt"}
    assert all(row["review"] == "approved" for row in names.values())
    assert (
        names["data/common_names/StarsNames.txt"]["license"] == "LicenseRef-IAU-Standard-Star-Names"
    )
    assert names["data/common_names/NebulaNames.txt"]["license"] == "CC-BY-SA-4.0"


def test_name_tables_reproduce_native_lookup_formats() -> None:
    tables = build(ROOT)
    for name, body in tables.items():
        assert body.encode() == (ROOT / OUTPUT / name).read_bytes(), name
    stars = {row[9:]: int(row[:6]) for row in tables["StarsNames.txt"].splitlines()}
    assert len(stars) == 469 and stars["Sirius"] == 2491 and stars["Vega"] == 7001
    nebulae = tables["NebulaNames.txt"].splitlines()
    assert len(nebulae) == 157
    assert "5.58791111 ; -5.38966667 ; Orion Nebula" in nebulae
