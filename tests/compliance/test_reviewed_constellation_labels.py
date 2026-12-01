# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

from tools.data_pipeline.constellation_labels import OUTPUT, build

ROOT = Path(__file__).resolve().parents[2]


def test_constellation_labels_use_reviewed_latin_fallback() -> None:
    rows = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    labels = {
        row["path"]: row for row in rows if row["path"].startswith("data/constellation/constlabel")
    }
    assert set(labels) == {"data/constellation/constlabel.cla"}
    row = labels["data/constellation/constlabel.cla"]
    assert row["review"] == "approved" and row["license"] == "BSD-3-Clause"


def test_label_table_reproduces_all_iau_abbreviations() -> None:
    output = build(ROOT)
    assert output.encode("utf-8") == (ROOT / OUTPUT).read_bytes()
    labels = [line.split(" ; ") for line in output.splitlines() if not line.startswith(";")]
    assert len(labels) == 89
    assert len({label[2] for label in labels}) == 88
    assert [label[3] for label in labels if label[2] == "Ser"] == ["Serpens Caput", "Serpens Cauda"]
