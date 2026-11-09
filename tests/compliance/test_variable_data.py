# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_undocumented_variable_and_asteroid_samples_are_not_distributed() -> None:
    vector = json.loads((ROOT / "tests/data/retired-variable-data.json").read_text())
    records = vector["files"]
    assert len(records) == 96
    assert len({r["source_path"] for r in records}) == 96
    installed = {r["installed_path"] for r in records if r["installed_path"]}
    assert len(installed) == 95
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    pending = json.loads((ROOT / "data/known-pending.json").read_text())
    listed = set((ROOT / "tools/data.lst").read_text().splitlines())
    assert not installed.intersection(listed | set(pending) | {r["path"] for r in manifest})
    assert all(not (ROOT / r["source_path"]).exists() for r in records)
    assert all(len(r["sha256"]) == 64 and r["size"] > 0 for r in records)


def test_variable_observer_retains_explicit_file_import_and_handles_empty_startup() -> None:
    source = (ROOT / "varobs/variables1.pas").read_text()
    assert "if planname = '' then exit;" in source
    assert "if not FileExistsUTF8(planname) then planname := '';" in source
    assert "planname := opendialog1.FileName;" in source
    assert "united.txt is not bundled; select a chart directory containing your own copy." in source
    main = (ROOT / "skychart/pu_main.pas").read_text()
    handler = main.split("procedure Tf_main.MenuUpdAsteroidClick", 1)[1].split("end;", 2)
    assert "UpdateAstExt;" in "end;".join(handler)
    assert "https://vsx.aavso.org/" in (ROOT / "docs/provenance/variable-data.md").read_text()
