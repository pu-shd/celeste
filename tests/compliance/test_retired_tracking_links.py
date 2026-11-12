# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Current documentation must resolve tracking links without the retired repository."""

import hashlib
import json
from pathlib import Path

# Approved clean-room specifications and reviews retain their original bytes.
FROZEN_SPECIFICATIONS = {
    "docs/specs/enhedits-final-review.md": (
        "4606416a54445032812f5d1ae31797b0e3207217255930992687ca3833226023"
    ),
    "docs/specs/enhedits-runtime-review.md": (
        "401bec8cb2193bcabe0c8d42b895d1756ae8f832efc5a00da411e388d455be5c"
    ),
    "docs/specs/enhedits-runtime.md": (
        "3a4528364421f5b5a53f2feea83c4b7f0fbd8db011722077e3cf6e1ff4270eae"
    ),
    "docs/specs/enhedits-scoped-review.md": (
        "4f23282543ed621c50f71310406e254d0c7c11fe144ffe054b4b8ccd6f3bb723"
    ),
    "docs/specs/enhedits.md": ("f6b42f23497c57eec95ec3f6f8de01b69311b566f2af75aa7d10a2c88ba7d035"),
    "docs/provenance/component-finding-review.md": (
        "5cb59d2faa77faba359657b6f1e120d3d659b4a239a955ce76f252b6e984971a"
    ),
}


def test_current_tracking_links_use_navceleste() -> None:
    root = Path(__file__).resolve().parents[2]
    documents = [root / "README.NavCeleste.md", *sorted((root / "docs").rglob("*.md"))]
    remaining = [
        str(path.relative_to(root))
        for path in documents
        if str(path.relative_to(root)) not in FROZEN_SPECIFICATIONS
        and "https://github.com/pu-shd/cartes" in path.read_text()
    ]
    assert remaining == [], "Retired tracking URLs remain in: " + ", ".join(remaining)


def test_current_scan_reviews_and_ledger_link_to_migrated_tracking() -> None:
    root = Path(__file__).resolve().parents[2]
    findings = json.loads((root / "config/scancode-known-exceptions.json").read_text())["files"]
    assert len(findings) == 20
    assert all(
        row["issue"].startswith("https://github.com/pu-shd/navceleste/issues/")
        for row in findings.values()
    )
    ledger = json.loads((root / "docs/provenance/rights-review-ledger.json").read_text())
    assert ledger["tracking_issue"] == "https://github.com/pu-shd/navceleste/issues/109"
    assert ledger["release_approved"] is False
    assert ledger["counts"] == {"reuse": 469, "scancode": 20, "installed_data": 109}


def test_frozen_clean_room_records_retain_exact_original_bytes() -> None:
    root = Path(__file__).resolve().parents[2]
    for relative, expected in FROZEN_SPECIFICATIONS.items():
        assert hashlib.sha256((root / relative).read_bytes()).hexdigest() == expected
