# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_libsql_documentation_metadata_matches_existing_package_election() -> None:
    proof = json.loads((ROOT / "docs/provenance/libsql-documentation-election.json").read_text())
    original = ROOT / proof["path"]
    assert hashlib.sha256(original.read_bytes()).hexdigest() == proof["sha256"]
    metadata = ROOT / (proof["path"] + ".license")
    assert "SPDX-License-Identifier: GPL-3.0-or-later" in metadata.read_text()
    assert "Rene Tegel and libsql contributors" in metadata.read_text()
    exceptions = json.loads((ROOT / "config/scancode-known-exceptions.json").read_text())["files"]
    assert proof["path"] + ".license" not in exceptions
    mal = (ROOT / "skychart/component/libsql/ModifiedArtisticLicense.txt").read_text()
    assert "Forks of this package are allowed to change licensing type" in mal
    assert "library, application or documentation" in mal
    notices = (ROOT / "NOTICES.txt").read_text()
    assert "catoastro distributes its fork of the libsql package" in notices
    assert "GPL-3.0-or-later" in notices
    for name, digest in proof["evidence"].items():
        assert hashlib.sha256((ROOT / name).read_bytes()).hexdigest() == digest
