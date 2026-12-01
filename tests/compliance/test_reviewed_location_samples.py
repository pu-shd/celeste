# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

from tools.data_pipeline.location_samples import OUTPUT, build

ROOT = Path(__file__).resolve().parents[2]
SAMPLES = {"country.dat", "world.dat", "us.dat"}


def test_startup_location_samples_have_an_approved_source() -> None:
    rows = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    reviewed = {row["path"]: row for row in rows}
    for name in sorted(SAMPLES):
        row = reviewed["data/sample/" + name]
        assert row["review"] == "approved", name
        assert row["license"] == "CC-BY-4.0"
        assert row["pipeline"] == "tools/data_pipeline/location_samples.py"


def test_geonames_snapshot_rebuilds_startup_tables() -> None:
    generated = build(ROOT)
    assert set(generated) == SAMPLES
    for name, output in generated.items():
        assert output.encode("utf-8") == (ROOT / OUTPUT / name).read_bytes(), name
    countries = [line.split("\t") for line in generated["country.dat"].splitlines()]
    us = [line.split("\t") for line in generated["us.dat"].splitlines()]
    world = [line.split("\t") for line in generated["world.dat"].splitlines()]
    assert (len(countries), len(us), len(world)) == (303, 3413, 30842)
    country_keys = {row[0] for row in countries}
    assert len(country_keys) == len(countries)
    assert {row[12] for row in world} | {"US-" + row[3] for row in us} <= country_keys
    assert len({row[2] for row in world} | {row[0] for row in us}) == len(world) + len(us)
