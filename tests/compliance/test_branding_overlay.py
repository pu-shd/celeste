# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

import pytest

from tools.compliance.branding_overlay import overlay_text, parse_entries


def test_overlay_changes_product_messages_and_retains_translator_credit() -> None:
    original = (
        '#: u_translation.rsskycharts\nmsgid "Sky Charts"\nmsgstr "Cartes du Ciel"\n\n'
        '#: u_translation.rscdctranslator\nmsgid "Translator"\nmsgstr "Patrick Chevalley"\n'
    )
    overlay = overlay_text(original)
    entries = parse_entries(overlay)
    assert len(entries) == 1
    assert entries[0]["msgstr"] == "@PRODUCT_NAME@"
    assert "rscdctranslator" not in overlay
    assert all(entry["msgid"] != "Translator" for entry in entries)
    assert entries[0]["msgid"] == "Sky Charts"


def test_english_fallback_preserves_format_parameters() -> None:
    original = (
        "#: u_translation.rsanewversiono\n#, object-pascal-format\n"
        'msgid "A new version %s of Skychart is available.%sContinue?"\nmsgstr ""\n'
    )
    entry = parse_entries(overlay_text(original))[0]
    assert entry["msgstr"] == "A new version %s of @PRODUCT_NAME@ is available.%sContinue?"
    assert entry["msgid"].count("%s") == entry["msgstr"].count("%s")


def test_malformed_input_is_rejected() -> None:
    with pytest.raises(ValueError):
        parse_entries('#: u_translation.rsskycharts\nmsgid "unterminated\n')


def test_committed_overlays_match_original_po_sources_without_modifying_them() -> None:
    root = Path(__file__).resolve().parents[2]
    manifest = json.loads((root / "data/PROVENANCE.json").read_text())
    approved = {
        row["source_path"]
        for row in manifest["files"]
        if row["review"] == "approved" and row["license"] == "GPL-2.0-or-later"
    }
    originals = sorted((root / "tools/data/language").glob("skychart.*.po"))
    assert len(originals) == 19
    assert {file.name for file in (root / "branding/po").glob("skychart.*.po")} == {
        file.name for file in originals
    }
    for original in originals:
        overlay = root / "branding/po" / original.name
        assert (
            "SPDX-License-Identifier: GPL-3.0-or-later"
            in (root / "branding/po" / (original.name + ".license")).read_text()
        )
        assert overlay.read_text() == overlay_text(
            original.read_text(), use_translation=original.relative_to(root).as_posix() in approved
        )


def test_pending_translation_is_not_copied_under_an_invented_grant() -> None:
    original = (
        '#: u_translation.rsskycharthome\nmsgid "Skychart homepage"\nmsgstr "Accueil Skychart"\n'
    )
    fallback = parse_entries(overlay_text(original))[0]
    approved = parse_entries(overlay_text(original, use_translation=True))[0]
    assert fallback["msgstr"] == "@PRODUCT_NAME@ homepage"
    assert approved["msgstr"] == "Accueil @PRODUCT_NAME@"
