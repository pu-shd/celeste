# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_legacy_vector_identifiers_and_bodies_are_removed() -> None:
    for base in (ROOT / "skychart", ROOT / "varobs"):
        for path in base.rglob("*.pas"):
            assert not re.search(r"\bsofa_", path.read_text(encoding="latin1"), re.I), path
    assert (ROOT / "skychart/library/catalog/cdc_vector_math.inc").is_file()
    for relative in ("skychart/u_projection.pas", "skychart/library/catalog/skylibcat.pas"):
        assert "cdc_vector_math.inc" in (ROOT / relative).read_text(encoding="latin1")


def test_independent_vector_cases_are_required_on_both_platforms() -> None:
    assert "./scripts/vector-math-tests.sh" in (ROOT / "scripts/compile.sh").read_text()
    assert "vector-math-check" in (ROOT / "skychart/Makefile.in").read_text()
