# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

from tools.data_pipeline.planet_display import OUTPUT, outputs

ROOT = Path(__file__).resolve().parents[2]
GLYPHS = {f"symbol{body}.png" for body in (1, 2, 4, 5, 6, 7, 8, 9, 10, 11)}
CONFIGS = {"xplanet.config", "xplanet2.config", "xplanet3.config"}


def test_planet_display_assets_have_an_approved_source() -> None:
    rows = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    assets = {row["path"]: row for row in rows}
    for name in sorted(GLYPHS | CONFIGS):
        row = assets["data/planet/" + name]
        assert row["review"] == "approved", name
        assert row["license"] == "GPL-3.0-or-later"


def test_generated_planet_display_assets_match_the_shipped_files() -> None:
    generated = outputs()
    assert set(generated) == GLYPHS | CONFIGS
    assert len({generated[name] for name in GLYPHS}) == len(GLYPHS)
    for name, payload in generated.items():
        assert (ROOT / OUTPUT / name).read_bytes() == payload, name
    assert b"[sun]\nmagnify=" in generated["xplanet.config"]
    assert b"[earth]\nmagnify=" not in generated["xplanet2.config"]
    assert b"[earth]\nmagnify=" in generated["xplanet3.config"]
