# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_variable_aliases_use_the_observers_private_file() -> None:
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    assert "data/alias/varcross.txt" not in {row["path"] for row in manifest["files"]}
    assert not (ROOT / "tools/data/alias/varcross.txt").exists()
    assert "catalog.LoadVariableAlias(PrivateDir)" in (ROOT / "skychart/pu_main.pas").read_text()
    assert "GCVS RT SGR=MY_RT_SGR" in (ROOT / "tools/data/alias/example.txt").read_text()
