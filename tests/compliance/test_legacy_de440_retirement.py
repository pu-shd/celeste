# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_short_span_de440_archive_is_replaced_by_the_approved_default() -> None:
    archive = "BaseData/data_jpleph.tgz"
    assert not (ROOT / archive).exists()
    sources = json.loads((ROOT / "data/install-sources.json").read_text())
    assert all(row["source_path"] != archive for row in sources["archives"])
    records = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    assert all(row["source_path"] != archive for row in records)
    current = {row["path"]: row for row in records}
    for number in (1, 2):
        assert current[f"data/jpleph/default-de441-{number}.bsp"]["review"] == "approved"
    assert "InstData data_jpleph" not in (ROOT / "tools/install_data.sh").read_text()
    assert "InstData data_jpleph" not in (ROOT / "tools/install_win_data.sh").read_text()
