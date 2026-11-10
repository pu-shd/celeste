# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path


def test_quoted_optional_data_terms_are_pinned_declarative_metadata() -> None:
    root = Path(__file__).resolve().parents[2]
    path = root / "data/optional/hipparcos.json"
    document = json.loads(path.read_text())
    unit = (root / "skychart/cu_optionalstars.pas").read_text()
    ui = (root / "skychart/cu_optionalstars_ui.pas").read_text()
    assert document["terms"]["text"] not in unit
    assert document["terms"]["license_url"] not in unit + ui
    assert hashlib.sha256(path.read_bytes()).hexdigest() in unit
    assert "LoadOptionalHipMetadata" in unit
    assert "data/optional/hipparcos.json" in (root / "install_darwin.sh").read_text()
