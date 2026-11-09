# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_optional_grappa_reader_and_runtime_hooks_are_retired() -> None:
    original = json.loads((ROOT / "tests/origins/grappa-before.json").read_text())
    assert len(original["files"]) == 7
    assert original["retired_catalog"] == {"type": "variable star", "id": 4}
    assert not (ROOT / "skychart/u_grappavar.pas").exists()
    for name in [
        "pu_main.pas",
        "pu_detail.pas",
        "fu_chart.pas",
        "pu_updcatalog.pas",
        "cdc.lpr",
        "cdc.lpi",
    ]:
        text = (ROOT / "skychart" / name).read_text().lower()
        assert "u_grappavar" not in text
        assert "readgrappavar(" not in text
        assert "searchgrappavar(" not in text
        assert "opengrappavar(" not in text
        assert "closegrappavar" not in text
    detail = (ROOT / "skychart/pu_detail.pas").read_text()
    assert "Button4.Visible:=false;" in detail
    installer = (ROOT / "skychart/pu_updcatalog.pas").read_text()
    assert "if (row[0]='variable star')and(StrToIntDef(row[9],-1)=4) then continue;" in installer
    assert installer.index("if row.Count<14 then continue;") < installer.index(
        "StrToIntDef(row[9],-1)=4"
    )
