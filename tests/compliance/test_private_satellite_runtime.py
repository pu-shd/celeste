# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_satellite_tool_and_catalog_are_private_runtime_inputs() -> None:
    assert not (ROOT / "tools/data/quicksat").exists()
    assert not (ROOT / "tools/nonfree.lst").exists()
    calendar = (ROOT / "skychart/pu_calendar.pas").read_text()
    assert "prgdir := slash(SatDir);" in calendar
    assert "FileExistsUTF8(prgdir + 'quicksat.exe')" in calendar
    assert "FileExistsUTF8(prgdir + 'quicksat.mag')" in calendar
    assert "satmag, sattle, SatDir, SatDir" in calendar
    for path in (ROOT / "tools/Makefile.in", ROOT / "Makefile.in", ROOT / "tools/data.lst"):
        assert "install_nonfree" not in path.read_text()
        assert "quicksat" not in path.read_text().casefold()
