# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_kept_data_notices_include_every_required_credit() -> None:
    notice = (ROOT / "NOTICES.txt").read_text()
    for credit in [
        "Mattia Verga",
        "OpenNGC",
        "CC-BY-SA-4.0",
        "ESA/Gaia/DPAC",
        "Gaia Multilateral Agreement",
        "V/137",
        "I/239",
        "V/50",
        "IV/27A",
        "CDS",
        "Strasbourg",
        "JPL DE440/DE441",
        "lnxp2000p2050.440",
        "Park et al.",
        "NAIF",
        "IERS",
        "USNO",
        "BIPM",
        "Minor Planet Center",
        "Fred Espenak",
        "Jean Meeus",
        "MIT",
        "LGPL-3.0-or-later",
        "SVG",
    ]:
        assert credit in notice, f"missing required credit: {credit}"
    for directory in ["openngc", "DSoutlines"]:
        local = (ROOT / f"tools/cat/{directory}/NOTICE.txt").read_text()
        assert "Mattia Verga" in local and "CC-BY-SA-4.0" in local
