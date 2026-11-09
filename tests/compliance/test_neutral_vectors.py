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


def test_slalib_short_license_label_is_backed_by_full_primary_grants() -> None:
    import json

    evidence = json.loads((ROOT / "docs/provenance/slalib-grants.json").read_text())
    assert evidence["commit"] == "2a1ac7242eb2d595d7547b0329b066ea922d8bb7"
    assert len(evidence["files"]) == 8
    assert all(
        row["grant"] == "GPL-2.0-or-later" and len(row["sha256"]) == 64 for row in evidence["files"]
    )
    source = (ROOT / "skychart/u_projection.pas").read_text(encoding="latin1")
    section = source.split("// Refraction from slalib", 1)[1]
    assert "// SPDX-License-Identifier: GPL-2.0-or-later" in section
    assert "// P.T.Wallace   Starlink" in section
    assert "// License: GPL\n" not in section


def test_pascal_public_declarations_match_shared_implementation_parameters() -> None:
    shared = (ROOT / "skychart/library/catalog/cdc_vector_math.inc").read_text()
    pattern = re.compile(r"^(?:procedure|function)\s+(\w+)\([^\n]*;\s*$", re.M | re.I)
    definitions = {
        match[1].lower(): "".join(match[0].lower().split()) for match in pattern.finditer(shared)
    }
    interface = (
        (ROOT / "skychart/u_projection.pas")
        .read_text(encoding="latin1")
        .split("implementation", 1)[0]
    )
    public = [match for match in pattern.finditer(interface) if match[1].lower() in definitions]
    assert len(public) == 16
    for declaration in public:
        assert "".join(declaration[0].lower().split()) == definitions[declaration[1].lower()]


def test_license_metadata_does_not_reintroduce_unversioned_bare_label() -> None:
    source = (ROOT / "skychart/u_projection.pas").read_text(encoding="latin1")
    assert not re.search(r"\bGPL\b(?!-[0-9])", source)
