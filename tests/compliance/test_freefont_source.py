# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
import re
import struct
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_bundled_font_has_original_grant_and_complete_preferred_source() -> None:
    record = json.loads((ROOT / "data/font-source.json").read_text())
    font = ROOT / record["font"]["path"]
    assert font.stat().st_size == 299136
    assert hashlib.sha256(font.read_bytes()).hexdigest() == record["font"]["sha256"]
    assert record["license"] == "GPL-3.0-or-later WITH Font-exception-2.0"
    assert record["normalization"] == (
        "Only head checksumAdjustment/created/modified fields ignored; "
        "every other table byte identical"
    )
    normalized = bytearray(font.read_bytes())
    tables = struct.unpack_from(">H", normalized, 4)[0]
    for index in range(tables):
        position = 12 + 16 * index
        tag, _, offset, length = struct.unpack_from(">4sIII", normalized, position)
        if tag == b"head":
            assert length == 54
            normalized[position + 4 : position + 8] = b"\0" * 4
            normalized[offset + 8 : offset + 12] = b"\0" * 4
            normalized[offset + 20 : offset + 36] = b"\0" * 16
    assert hashlib.sha256(normalized).hexdigest() == record["normalized_sha256"]
    dsc = next(row for row in record["inputs"] if row["path"].endswith(".dsc"))
    source_control = (ROOT / dsc["path"]).read_text()
    source_hashes = {
        name: (digest, int(size))
        for digest, size, name in re.findall(
            r"^ ([0-9a-f]{64}) ([0-9]+) (\S+)$", source_control, re.M
        )
    }
    for row in record["inputs"]:
        path = ROOT / row["path"]
        assert path.stat().st_size == row["size"]
        assert hashlib.sha256(path.read_bytes()).hexdigest() == row["sha256"]
        if not path.name.endswith(".dsc"):
            assert source_hashes[path.name] == (row["sha256"], row["size"])
    source = next(row for row in record["inputs"] if row["path"].endswith(".orig.tar.xz"))
    with tarfile.open(ROOT / source["path"]) as archive:
        names = archive.getnames()
        assert any(name.endswith("/sfd/FreeMonoBold.sfd") for name in names)
        assert any(name.endswith("/Makefile") for name in names)
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    row = next(r for r in manifest["files"] if r["path"] == "data/planet/FreeMonoBold.ttf")
    assert row["review"] == "approved" and row["license"] == record["license"]
    assert "FreeMonoBold.ttf" not in "\n".join(
        json.loads((ROOT / "data/known-pending.json").read_text())
    )
