# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Validate the exact O4 interpretation and its unchanged original grant evidence."""

from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

AUTHORIZED = frozenset(
    {
        "skychart/component/indiclient/" + name + ".pas"
        for name in ("indiapi", "indibaseclient", "indibasedevice", "indiblobclient", "indicom")
    }
    | {"skychart/fu_config_system.pas", "skychart/pu_config_system.pas"}
)
EVIDENCE = frozenset(
    {
        "skychart/gpl.txt",
        "system_integration/MacOSX/readme.txt",
        "skychart/component/indiclient/pu_indigui.pas",
    }
)
# Supporting evidence whose grant is its notice, not its whole file. Upstream may change
# the code around it; the exact original notice bytes stay pinned.
NOTICE_EVIDENCE = frozenset({"skychart/component/indiclient/pu_indigui.pas"})
GPL2_MARKER = b"This program is free software;"
GPL3_MARKER = b"This program is free software:"

RAW_ELECTIONS = {
    "GPL-2.0-or-later AND GPL-1.0-or-later": "GPL-2.0-or-later",
    "GPL-2.0-or-later AND GPL-2.0-only": "GPL-2.0-or-later",
    "GPL-2.0-or-later AND GPL-2.0-only AND NTP-0": "GPL-2.0-or-later AND NTP-0",
}


def notice_digest(content: bytes, marker: bytes = GPL2_MARKER) -> str:
    comments = re.findall(rb"\{(?!\$).*?\}", content, flags=re.S)
    notices = [
        item for item in comments if marker in item and b"GNU General Public License" in item
    ]
    if len(notices) != 1:
        raise ValueError("exactly one original GPL notice is required")
    return hashlib.sha256(notices[0]).hexdigest()


def load_interpretations(root: Path) -> dict[str, dict[str, str]]:
    document = json.loads((root / "docs/provenance/indi-or-later.json").read_text())
    if document.get("schema_version") != 1 or document.get("owner_decision") != "O4":
        raise ValueError("missing owner O4 authorization")
    records = document.get("records")
    if not isinstance(records, list) or any(not isinstance(row, dict) for row in records):
        raise ValueError("unparsed O4 source inventory")
    paths = [row.get("path") for row in records]
    if len(set(paths)) != len(paths) or set(paths) != AUTHORIZED | EVIDENCE:
        raise ValueError("O4 inventory differs from the exact authorized scope")
    result: dict[str, dict[str, str]] = {}
    for row in records:
        path = row["path"]
        source = root / path
        if not source.is_file() or not source.resolve().is_relative_to(root.resolve()):
            raise ValueError("missing or unsafe O4 evidence")
        if not isinstance(row.get("sha256"), str) or not re.fullmatch(
            r"[0-9a-f]{64}", row["sha256"]
        ):
            raise ValueError("missing historical O4 file identity")
        content = source.read_bytes()
        if path in EVIDENCE:
            if "choice" in row:
                raise ValueError("original program-wide O4 evidence changed")
            if path in NOTICE_EVIDENCE:
                if row.get("notice_sha256") != notice_digest(content, GPL3_MARKER):
                    raise ValueError("original O4 GUI notice changed")
            elif hashlib.sha256(content).hexdigest() != row["sha256"]:
                raise ValueError("original program-wide O4 evidence changed")
            continue
        if row.get("choice") != "GPL-2.0-or-later" or row.get("notice_sha256") != notice_digest(
            content
        ):
            raise ValueError("original O4 license notice changed")
        if (
            row.get("scan_expression") not in RAW_ELECTIONS
            or row.get("effective_expression") != RAW_ELECTIONS[row["scan_expression"]]
        ):
            raise ValueError("unreviewed O4 scanner expression")
        result[path] = {
            "notice_sha256": row["notice_sha256"],
            "scan_expression": row["scan_expression"],
            "choice": row["choice"],
            "effective_expression": row["effective_expression"],
        }
    return result
