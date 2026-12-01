# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

from tools.data_pipeline.theme_icon_index import INDEX, render

ROOT = Path(__file__).resolve().parents[2]
NATIVE_FALLBACK_ASSETS = {"arrow.bmp", "compass.bmp", "retic.cur"}


def test_legacy_theme_bitmaps_are_replaced_by_live_native_fallbacks() -> None:
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    assert NATIVE_FALLBACK_ASSETS.isdisjoint(Path(row["path"]).name for row in manifest["files"])
    for name in NATIVE_FALLBACK_ASSETS:
        assert not (ROOT / "tools/data/Themes/default" / name).exists()
    source = (ROOT / "skychart/pu_main.pas").read_text()
    assert "crRetic := crCross" in source
    renderer = (ROOT / "skychart/cu_plot.pas").read_text()
    compass_render = renderer[renderer.index("// compass\n") :]
    assert "compassrose.Width > 0" in compass_render
    assert "compassarrow.Width > 0" in compass_render
    assert "cbmp.EllipseAntialias(rosex, rosey" in compass_render


def test_icon_index_reproduces_all_reviewed_pairs() -> None:
    expected = render(ROOT / "data/themes.json")
    assert len(expected.splitlines()) == 136
    assert (ROOT / INDEX).read_text() == expected
