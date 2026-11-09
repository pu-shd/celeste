# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_synedit_gpl_election_is_in_distributed_notice() -> None:
    notice = (ROOT / "NOTICES.txt").read_text()
    assert "SynEdit" in notice
    assert "GPL-2.0-or-later" in notice
    assert "GPL version 3 or any later version" in notice
    assert "62c14a4d18c81f222127d42ce9b89b922c63fcbf" in notice
    assert "original dual-license notices" in notice
    provenance = (ROOT / "docs/provenance/synedit.md").read_text()
    assert "Contributors.txt" in provenance
    assert "MPL-1.1" in provenance
