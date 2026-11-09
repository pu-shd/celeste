# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Replacement integration and fail-closed linker evidence regressions."""

from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]


def test_replacement_package_and_callers_have_no_retired_unit() -> None:
    assert not (ROOT / "skychart/component/enhedits").exists()
    assert (ROOT / "skychart/component/catoedits/cdcEdits.pas").is_file()
    import re

    for directory in ("skychart", "varobs"):
        for path in (ROOT / directory).rglob("*"):
            if path.is_file() and path.suffix in {".pas", ".lpr", ".lpi", ".lpk", ".in"}:
                assert not re.search(r"\benhedits?\b", path.read_text(errors="replace"), re.I), path


def test_link_map_accepts_replacement_and_rejects_retired_or_missing_evidence(
    tmp_path: Path,
) -> None:
    from tools.compliance.edit_link_map import check

    path = tmp_path / "cdc.map"
    for text in (
        "",
        "unrecognized map",
        " .text 0x01 0x10 cdcEdits.o\n ENHEDITS_$$_INIT",
        "[ 1] /lib/enhedit.o\n CDCEDITS_$$_INIT",
    ):
        path.write_text(text)
        with pytest.raises(ValueError):
            check(path)
    path.unlink()
    with pytest.raises(OSError):
        check(path)
    for text in (
        " .text 0x01 0x10 cdcEdits.o\n CDCEDITS_$$_TLONGEDIT_$__$$_GETVALUE",
        "[ 1] /units/cdcedits.o\n[ 2] /units/catoedits.o",
    ):
        path.write_text(text)
        check(path)


def test_link_map_gate_covers_every_application_and_vector_binary() -> None:
    for relative in ("skychart/Makefile.in", "varobs/Makefile.in", "scripts/edit-vectors.sh"):
        text = (ROOT / relative).read_text()
        assert "edit_link_map" in text, relative
        assert "-Xm" in text, relative
