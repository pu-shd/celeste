# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

from pathlib import Path

from tools.compliance import source_grants

ROOT = Path(__file__).resolve().parents[2]


def test_exact_webp_wrapper_preserves_copyright_and_additional_patent_terms() -> None:
    name = "skychart/component/bgrabitmap/libwebp.pas"
    record = source_grants.load(ROOT, required=True)[name]
    assert record["scan_expression"] == (
        "BSD-3-Clause AND LicenseRef-scancode-google-patent-license-webm"
    )
    assert record["effective_expression"] == (
        "BSD-3-Clause AND LicenseRef-BGRABitmap-11.6.6-Modified-LGPL-3.0"
    )
    original = (ROOT / name).read_bytes()
    assert b"http://www.webmproject.org/license/software/" in original
    assert b"http://www.webmproject.org/license/additional/" in original
    assert source_grants.resolve({name: record}, name, original, record["scan_expression"])
    terms = (ROOT / "LICENSES/LicenseRef-WebM-Additional-IP-Grant.txt").read_text()
    assert "patent license to" in terms
    assert "shall terminate as of the date" in terms
    assert "claims that would be infringed only as a consequence of further modification" in terms
    dep5 = (ROOT / ".reuse/dep5").read_text()
    block = dep5.split("Files: " + name + "\n", 1)[1].split("\n\n", 1)[0]
    assert "BSD-3-Clause" in block and "LicenseRef-WebM-Additional-IP-Grant" in block
