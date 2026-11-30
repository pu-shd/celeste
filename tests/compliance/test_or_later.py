# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import hashlib
import json
from pathlib import Path

from tools.compliance.interpretations import (
    GPL3_MARKER,
    NOTICE_EVIDENCE,
    load_interpretations,
    notice_digest,
)

ROOT = Path(__file__).resolve().parents[2]


def test_explicit_gpl3_indi_gui_notice_is_not_mislabeled_gpl2() -> None:
    path = ROOT / "skychart/component/indiclient/pu_indigui.pas"
    text = path.read_text()
    assert text.splitlines()[0] == "// SPDX-License-Identifier: GPL-3.0-or-later"
    assert "either version 3 of the License, or" in text


def test_or_later_interpretation_is_explicitly_owner_authorized() -> None:
    memo = (ROOT / "docs/provenance/indi-or-later.md").read_text()
    assert "O4" in memo and "GPL-2.0-or-later" in memo
    assert "upstream confirmation has not been received" in memo
    assert "gpl.txt alone" in memo
    assert "system_integration/MacOSX/readme.txt" in memo
    for name in ("indiapi", "indibaseclient", "indibasedevice", "indiblobclient", "indicom"):
        assert name + ".pas" in memo


def test_interpretation_inventory_preserves_notices_and_historical_source_hashes() -> None:
    data = json.loads((ROOT / "docs/provenance/indi-or-later.json").read_text())
    rows = {row["path"]: row for row in data["records"]}
    expected = {
        "skychart/component/indiclient/" + name + ".pas"
        for name in ("indiapi", "indibaseclient", "indibasedevice", "indiblobclient", "indicom")
    } | {"skychart/fu_config_system.pas", "skychart/pu_config_system.pas"}
    assert {name for name, row in rows.items() if "choice" in row} == expected
    assert set(load_interpretations(ROOT)) == expected
    for name, row in rows.items():
        if "choice" in row:
            assert notice_digest((ROOT / name).read_bytes()) == row["notice_sha256"]
            assert len(row["sha256"]) == 64  # Original full-file identity remains historical.
        elif name in NOTICE_EVIDENCE:
            content = (ROOT / name).read_bytes()
            assert notice_digest(content, GPL3_MARKER) == row["notice_sha256"]
            assert len(row["sha256"]) == 64  # Original full-file identity remains historical.
        else:
            assert hashlib.sha256((ROOT / name).read_bytes()).hexdigest() == row["sha256"]
