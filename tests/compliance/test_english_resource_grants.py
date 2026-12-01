# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

from tools.compliance import source_grants
from tools.compliance.branding_overlay import overlay_text, parse_entries

ROOT = Path(__file__).resolve().parents[2]


def test_english_templates_are_projections_of_the_reviewed_program_resources() -> None:
    document = json.loads((ROOT / "docs/provenance/english-resource-grants.json").read_text())
    assert {row["path"] for row in document["files"]} == {
        "tools/data/language/skychart.en.po",
        "tools/data/language/skychart.po",
    }
    grant = source_grants.load(ROOT, required=True)["skychart/u_translation.pas"]
    assert grant["effective_expression"] == "GPL-2.0-or-later"
    source = (ROOT / "skychart/u_translation.pas").read_bytes()
    assert hashlib.sha256(source).hexdigest() == document["resource_unit_sha256"]
    assert (
        hashlib.sha256((ROOT / document["evidence"]).read_bytes()).hexdigest()
        == (document["evidence_sha256"])
    )
    assert (
        hashlib.sha256(source.removeprefix(source_grants.MODIFICATION_NOTICE)).hexdigest()
        == (grant["original_sha256"])
    )
    pattern = r"\b(rs\w+)\s*=\s*((?:'(?:''|[^'])*'|#[0-9]+|\s|\+)+);"
    values = {}
    for match in re.finditer(pattern, source.decode()):
        pieces = re.findall(r"'((?:''|[^'])*)'|#([0-9]+)", match[2])
        values[match[1].lower()] = "".join(
            text.replace("''", "'") if not number else chr(int(number)) for text, number in pieces
        )
    assert len(values) == 1576
    expected_legacy = {
        "Patrick Chevalley, Marc Fokker": "Patrick Chevalley",
        "Diconnected": "Disconnected",
        "M.": "M",
    }
    for row in document["files"]:
        raw = (ROOT / row["path"]).read_bytes()
        assert hashlib.sha256(raw).hexdigest() == row["sha256"]
        assert "msgid_plural" not in raw.decode()
        entries = [entry for entry in parse_entries(raw.decode()) if entry["msgid"]]
        assert len(entries) == 1576
        assert {entry["msgid"] for entry in entries} == set(values.values())
        differences = {
            entry["msgid"]: entry["msgstr"]
            for entry in entries
            if entry.get("msgstr", "") not in ("", entry["msgid"])
        }
        if row["path"].endswith("skychart.en.po"):
            for entry in entries:
                refs = re.findall(r"u_translation\.(rs\w+)", entry["comments"])
                assert refs and any(values.get(ref.lower()) == entry["msgid"] for ref in refs)
            assert differences == expected_legacy
            assert overlay_text(raw.decode()) == overlay_text(raw.decode(), use_translation=True)
        else:
            assert differences == {}


def test_english_approval_does_not_extend_to_other_translators_or_change_payloads() -> None:
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]
    english = next(row for row in manifest if row["path"] == "data/language/skychart.en.po")
    assert english["license"] == "GPL-2.0-or-later" and english["review"] == "approved"
    pending = json.loads((ROOT / "data/known-pending.json").read_text())
    assert english["path"] not in pending
    french = next(row for row in manifest if row["path"] == "data/language/skychart.fr.po")
    assert french["evidence"] == "docs/provenance/reviewed-locales.md"
    assert french["evidence"] != english["evidence"]
    assert all(row["path"] != "data/language/skychart.de.po" for row in manifest)
    exceptions = json.loads((ROOT / ".reuse/known-exceptions.json").read_text())["files"]
    for name in ("tools/data/language/skychart.en.po", "tools/data/language/skychart.po"):
        assert name not in exceptions
        assert "GPL-2.0-or-later" in (ROOT / (name + ".license")).read_text()
