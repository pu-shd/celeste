# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_identity_is_central_and_all_bundle_ids_are_distinct() -> None:
    unit = ROOT / "skychart/cu_branding.pas"
    assert unit.is_file(), "missing canonical branding unit"
    text = unit.read_text()
    for value in (
        "Celeste",
        "io.github.pu-shd.celeste",
        "io.github.pu-shd.celeste.varobs",
        "io.github.pu-shd.celeste.catgen",
        "https://github.com/pu-shd/celeste/issues",
    ):
        assert "'" + value + "'" in text
    offenders = []
    for path in (ROOT / "skychart").glob("*.pas"):
        if path != unit:
            body = path.read_text(errors="replace")
            # Copyright attribution and immutable notices retain their authors.
            code = "\n".join(
                line for line in body.splitlines() if not line.lstrip().startswith("//")
            )
            if "'Celeste" in code or "'io.github.pu-shd.celeste" in code:
                offenders.append(path.name)
    assert not offenders, "scattered product identity: " + str(offenders)
