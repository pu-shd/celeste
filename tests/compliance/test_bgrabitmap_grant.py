# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LICENSE = "LicenseRef-BGRABitmap-11.6.6-Modified-LGPL-3.0"


def test_bgrabitmap_uses_its_actual_published_modified_lgpl_grant() -> None:
    grant = ROOT / "LICENSES" / (LICENSE + ".txt")
    assert grant.is_file(), "The current exception-only metadata is not the author's full grant"
    text = grant.read_text()
    assert "it applies to all units of the" in text
    assert "BGRABitmap library" in text
    assert "Version 3, 29 June 2007" in text
    assert "independent modules" in text
    document = json.loads((ROOT / "docs/provenance/bgrabitmap-grant.json").read_text())
    raw = grant.read_bytes()
    marker = b"\nOriginal upstream COPYING.LGPL.txt\n\n"
    modified, lgpl = raw.split(marker)
    modified = modified.removeprefix(b"Original upstream COPYING.modifiedLGPL.txt\n\n")
    assert (
        hashlib.sha256(modified).hexdigest()
        == document["upstream_files"]["COPYING.modifiedLGPL.txt"]
    )
    assert hashlib.sha256(lgpl).hexdigest() == document["upstream_files"]["COPYING.LGPL.txt"]
    assert (
        "BGRABitmapVersion = 11060600"
        in (ROOT / "skychart/component/bgrabitmap/bgrabitmaptypes.pas").read_text()
    )

    assert not (ROOT / "LICENSES/LGPL-3.0-linking-exception.txt").exists()
    original = json.loads((ROOT / "docs/provenance/bgrabitmap-original.json").read_text())
    assert len(original["records"]) == 178
    representative = next(
        row for row in original["records"] if row["path"].endswith("/bgrabitmap.pas")
    )
    assert (
        representative["original_sha256"]
        == "93d026349c9018e6adf2386334fafea588ffb3160e4057c94d3555fecd3bc2b5"
    )
    for row in original["records"]:
        raw = (ROOT / row["path"]).read_bytes()
        assert LICENSE.encode() in raw
        assert b"Modified by catoastro contributors, 2026" in raw
        if row["had_spdx"]:
            restored = raw.replace(LICENSE.encode(), b"LGPL-3.0-linking-exception", 1)
        else:
            header = ("SPDX-License-Identifier: " + LICENSE + "\n").encode()
            if row["path"].endswith(".txt"):
                restored = raw.replace(header, b"", 1)
            else:
                restored = raw.replace(b"// " + header, b"", 1)
        if not row["had_notice"]:
            notice = (
                b"Modified by catoastro contributors, 2026.\n"
                if row["path"].endswith(".txt")
                else b"{ Modified by catoastro contributors, 2026. }\n"
            )
            restored = restored.removeprefix(notice)
        assert hashlib.sha256(restored).hexdigest() == row["original_sha256"], row["path"]


def test_bgrabitmap_positive_evidence_is_exact_and_fails_closed(tmp_path: Path) -> None:
    import shutil

    import pytest

    from tools.compliance import bgrabitmap_grant, scan_policy

    records = bgrabitmap_grant.load(ROOT, required=True)
    assert len(records) == 178
    rows = []
    for name, record in records.items():
        content = (ROOT / name).read_bytes()
        expression = record["scan_expressions"][0]
        assert bgrabitmap_grant.resolve(records, name, content, expression)
        assert bgrabitmap_grant.resolve(records, name, content + b" ", expression) is None
        assert bgrabitmap_grant.resolve(records, name + ".other", content, expression) is None
        assert bgrabitmap_grant.resolve(records, name, content, "GPL-2.0-only") is None
        rows.append(
            {
                "type": "file",
                "path": name,
                "scan_errors": [],
                "sha256": hashlib.sha256(content).hexdigest(),
                "detected_license_expression_spdx": expression,
            }
        )
    report = {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": rows,
    }
    result = scan_policy.check(ROOT, report, {}, expected=set(records))
    assert result["result"] == "pass", result
    assert len(result["interpretations"]) == 178
    assert (
        scan_policy.check(ROOT, report, {}, expected=set(records), approved=frozenset())["result"]
        == "fail"
    )
    assert not scan_policy.compatible("LGPL-3.0-linking-exception")
    document = json.loads((ROOT / bgrabitmap_grant.MANIFEST).read_text())
    for name in [bgrabitmap_grant.MANIFEST, *document["evidence"]]:
        target = tmp_path / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, target)
    assert bgrabitmap_grant.load(tmp_path, required=True)
    for name in [bgrabitmap_grant.MANIFEST, *document["evidence"]]:
        target = tmp_path / name
        target.write_bytes(target.read_bytes() + b" ")
        with pytest.raises(ValueError):
            bgrabitmap_grant.load(tmp_path, required=True)
        shutil.copyfile(ROOT / name, target)
