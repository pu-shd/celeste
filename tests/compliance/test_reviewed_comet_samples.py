# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

from tools.data_pipeline.comet_samples import OUTPUT, build, designation

ROOT = Path(__file__).resolve().parents[2]
COMETS = {"Cometsample.dat", "historical_comet.txt"}


def test_comet_samples_have_an_approved_original_source() -> None:
    rows = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    reviewed = {row["path"]: row for row in rows}
    for name in sorted(COMETS):
        row = reviewed["data/sample/" + name]
        assert row["review"] == "approved", name
        assert row["license"] == "LicenseRef-JPL-SSD-Public-Domain"


def test_jpl_comet_solutions_rebuild_the_startup_and_historical_samples() -> None:
    samples = build(ROOT)
    assert set(samples) == COMETS
    for name, content in samples.items():
        assert content.encode("ascii") == (ROOT / OUTPUT / name).read_bytes(), name
    historical = samples["historical_comet.txt"].splitlines()
    current = samples["Cometsample.dat"].splitlines()
    assert (len(historical), len(current)) == (433, 1819)
    assert len({line[:12] for line in historical + current}) == 2252
    halley = next(line for line in historical if line.startswith("0001P"))
    assert halley[14:29] == "1986 02 08.4736"
    assert halley[30:39].strip() == "0.574864"
    assert halley[91:100] == " 5.5  3.2"
    assert designation("D/1993 F2-A", "1993 F2-A") == "    DJ93F02a"
    assert designation("D/1993 F2-P1", "1993 F2-P1") != designation("D/1993 F2-P2", "1993 F2-P2")
