# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
from pathlib import Path
from typing import Any

import pytest

from tools.compliance import scan_policy

ROOT = Path(__file__).resolve().parents[2]
EXPRESSION = "GPL-3.0-or-later AND (GPL-1.0-or-later AND GPL-3.0-or-later AND LGPL-3.0-or-later)"


def result(
    root: Path, name: str, content: bytes, expression: str, *, gpl3: bool = True
) -> dict[str, Any]:
    path = root / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(content)
    report = {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": [
            {
                "type": "file",
                "path": name,
                "sha256": hashlib.sha256(content).hexdigest(),
                "scan_errors": [],
                "detected_license_expression_spdx": expression,
            }
        ],
    }
    return scan_policy.check(
        root,
        report,
        {},
        expected={name},
        approved=scan_policy.APPROVED if gpl3 else scan_policy.APPROVED - {"GPL-3.0-or-later"},
    )


@pytest.mark.parametrize("filename", ["poly.c", "poly.h"])
def test_exact_explicit_gpl3_scamp_grant_resolves_classifier_overlap(
    tmp_path: Path, filename: str
) -> None:
    name = "skychart/library/wcs/" + filename
    outcome = result(tmp_path, name, (ROOT / name).read_bytes(), EXPRESSION)
    assert outcome["result"] == "pass"
    assert outcome["exceptions"] == []
    assert outcome["interpretations"][0]["effective_expression"] == "GPL-3.0-or-later"


@pytest.mark.parametrize("change", ["body", "notice", "prefix", "path", "expression", "allowlist"])
def test_scamp_interpretation_never_covers_changed_or_unapproved_input(
    tmp_path: Path, change: str
) -> None:
    name = "skychart/library/wcs/poly.c"
    content = (ROOT / name).read_bytes()
    expression = EXPRESSION
    if change == "body":
        content += b"\n/* changed implementation */\n"
    elif change == "notice":
        content = content.replace(b"either version 3", b"either version 2")
    elif change == "prefix":
        content = b"/* another claim */\n" + content
    elif change == "path":
        name = "skychart/library/wcs/another.c"
    elif change == "expression":
        expression += " AND GPL-2.0-only"
    outcome = result(tmp_path, name, content, expression, gpl3=change != "allowlist")
    assert outcome["result"] == "fail"
    assert outcome["errors"]
