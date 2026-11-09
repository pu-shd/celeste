# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_unlicensed_component_and_loader_are_absent() -> None:
    assert not (ROOT / "skychart/library/plan404").exists()
    for relative in ("skychart/cu_planet.pas", "skychart/pu_main.pas", "skychart/u_constant.pas"):
        text = (ROOT / relative).read_text().lower()
        assert "plan404" not in text, relative
        assert "lib404" not in text, relative
    for relative in (
        "skychart/library/Makefile.in",
        "install_darwin.sh",
        "install_win.sh",
        "install.cmd",
    ):
        assert "plan404" not in (ROOT / relative).read_text().lower(), relative


def test_fitted_and_primary_numerical_gates_remain_mandatory() -> None:
    text = (ROOT / "scripts/ephemeris-vectors.sh").read_text()
    assert "fitted_vectors" in text and "tests/ephemeris/vectors.pas" in text
    assert "./scripts/ephemeris-vectors.sh" in (ROOT / "scripts/compile.sh").read_text()
