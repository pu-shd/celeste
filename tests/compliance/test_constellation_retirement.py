# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_undocumented_named_figures_and_their_raw_inputs_are_removed() -> None:
    vector = json.loads((ROOT / "tests/constellations/retirement.json").read_text())
    expected_retired = {
        "tools/data/constellation/" + name
        for name in (
            "AstronomyMag-ConstL.cln",
            "ReyConstL.cln",
            "ReyConstLCoord.cln",
            "TirionConstL.cln",
            "TirionConstLCoord.cln",
            "src/figures/ReyConstL.txt",
            "src/figures/Tirion-Constellation.readme",
            "src/figures/Tirion-Constellations.xls",
        )
    }
    assert {row["path"] for row in vector["retired"]} == expected_retired
    assert len(vector["retired"]) == 8 and len(vector["retained"]) == 3
    install = (ROOT / "tools/data.lst").read_text().splitlines()
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    pending = json.loads((ROOT / "data/known-pending.json").read_text())
    for row in vector["retired"]:
        assert not (ROOT / row["path"]).exists()
        path = row["path"].removeprefix("tools/")
        assert path not in install and path not in pending
        assert path not in {r["path"] for r in manifest["files"]}
    from tools.compliance.star_retirement import COORDINATE_PATH, check

    retirement = check(ROOT)
    assert retirement["result"] == "pass", retirement["errors"]
    records = {row["path"]: row for row in manifest["files"]}
    for row in vector["retained"]:
        if row["path"] == COORDINATE_PATH:
            assert not (ROOT / row["path"]).exists()
            assert row["path"].removeprefix("tools/") not in install
        else:
            installed = row["path"].removeprefix("tools/")
            digest = hashlib.sha256((ROOT / row["path"]).read_bytes()).hexdigest()
            assert records[installed]["review"] == "approved"
            assert records[installed]["sha256"] == digest
            assert installed in install


def test_ui_file_picker_lists_only_the_kept_bundled_cln_files() -> None:
    form = (ROOT / "skychart/fu_config_display.lfm").read_text()
    assert "ConstlFile: TFileNameEdit" in form and "Constellation Figure|*.cln" in form
    files = {p.name for p in (ROOT / "tools/data/constellation").glob("*.cln")}
    assert files == {"IAU_ConstL.cln", "DefaultConstL.cln"}
    source = (ROOT / "skychart/pu_main.pas").read_text()
    assert "StringReplace(buf,'Tirion-Constellations.cln'" not in source
    assert (
        "cfgm.ConstLfile := 'data' + Pathdelim + 'constellation' + Pathdelim + 'IAU_ConstL.cln'"
        in source
    )
    assert "if FileExists(buf) then" in source
