# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_offline_docs_stage_twice_from_reviewed_source(tmp_path: Path) -> None:
    destination = tmp_path / "NavCeleste with spaces"
    for _ in range(2):
        subprocess.run(
            ["bash", str(ROOT / "tools/stage-docs.sh"), str(destination)],
            cwd=tmp_path,
            check=True,
        )
    names = {"navceleste-release-notes.txt", "navceleste-varobs.html"}
    assert {path.name for path in (destination / "doc").iterdir()} == names
    for name in names:
        assert (destination / "doc" / name).read_bytes() == (ROOT / "tools/doc" / name).read_bytes()
    assert not (ROOT / "tools/wiki_doc").exists()
    assert (
        "https://www.geonames.org/export/codes.html"
        in (ROOT / "skychart/pu_observatory_db.pas").read_text()
    )
