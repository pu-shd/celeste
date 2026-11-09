# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_about_credit_and_distributed_notice_are_required() -> None:
    source = (ROOT / "skychart/pu_about.pas").read_text()
    notice = (ROOT / "NOTICES.txt").read_text()
    for text in (source, notice):
        assert "made using RemObjects Pascal Script" in text
        assert "https://www.remobjects.com/ps.aspx" in text
    assert "ScriptCreditClick" in source
    assert "./scripts/about-credit.sh" in (ROOT / "scripts/compile.sh").read_text()
    assert "about-credit-check" in (ROOT / "skychart/Makefile.in").read_text()
