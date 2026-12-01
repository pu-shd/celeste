# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

import pytest

from tools.data_pipeline.earth_orientation import OUTPUT, derive_delta_t, select_rapid_solution

ROOT = Path(__file__).resolve().parents[2]


def test_earth_orientation_uses_the_government_works_data_record() -> None:
    rows = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    reviewed = {row["path"]: row for row in rows}
    for name in ("finals.data", "deltat.txt"):
        row = reviewed["data/deltat/" + name]
        assert row["review"] == "approved", name
        assert row["license"] == "LicenseRef-USNO-RSPC-Earth-Orientation"


def test_rapid_solution_rebuilds_delta_t_with_leap_seconds() -> None:
    folder = ROOT / OUTPUT
    raw = (folder / "finals.data").read_bytes()
    records = raw.splitlines()
    assert len(records) == 20063 and {len(line) for line in records} == {78}
    sample = records[0] + b" omitted fields\n" + b" " * 90 + b"\n"
    assert select_rapid_solution(sample) == records[0] + b"\n"
    leap = (folder / "leap-seconds.list").read_text()
    result = derive_delta_t(raw.decode("ascii"), leap)
    assert result == (folder / "deltat.txt").read_text()
    assert result.splitlines()[0] == "1973.0027\t43.3756\t0.0003"
    assert len(result.splitlines()) == 655
    with pytest.raises(ValueError, match="consecutive UTC days"):
        derive_delta_t((records[0] + b"\n" + records[2] + b"\n").decode("ascii"), leap)
