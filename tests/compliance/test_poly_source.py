# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_polynomial_import_is_the_explicitly_licensed_recorded_version() -> None:
    original = json.loads((ROOT / "tests/poly/original.json").read_text())
    assert original["observations"] == 462
    assert (
        hashlib.sha256((ROOT / "tests/poly/before.txt").read_bytes()).hexdigest()
        == original["before_sha256"]
    )
    assert (
        hashlib.sha256((ROOT / "tests/poly/vectors.c").read_bytes()).hexdigest()
        == original["recorder_sha256"]
    )
    for name, expected in {
        "poly.c": "7506723acd503fb0f8e7f6b0b651ddd1c023283cf5d1e4fabf0f667d221b64bf",
        "poly.h": "af962104fbad51ef3dd2746d05da46eb6aff416049a8ac22c064aa912999ef6b",
    }.items():
        raw = (ROOT / "skychart/library/wcs" / name).read_bytes()
        assert b"SPDX-License-Identifier: GPL-3.0-or-later" in raw
        assert b"Modified by catoastro contributors, 2026" in raw
        body = raw.split(b"/* CATOASTRO IMPORT NOTICE END */\n", 1)[1]
        assert hashlib.sha256(body).hexdigest() == expected
    header = (ROOT / "skychart/library/wcs/wcslib.h").read_text()
    assert '#include "poly.h"' in header
    assert "WCS_INVACCURACY" in header and "WCS_NGRIDPOINTS" in header


def test_macos_polynomial_fixture_comes_from_same_original_source_and_precision() -> None:
    linux = json.loads((ROOT / "tests/poly/original.json").read_text())
    macos = json.loads((ROOT / "tests/poly/macos-original.json").read_text())
    for key in ("source_sha256", "header_sha256", "recorder_sha256", "observations", "comparison"):
        assert linux[key] == macos[key]
    assert (
        hashlib.sha256((ROOT / "tests/poly/before-macos.txt").read_bytes()).hexdigest()
        == macos["before_sha256"]
    )
    runner = (ROOT / "scripts/poly-vectors.sh").read_text()
    assert "expected=tests/poly/before-macos.txt" in runner
    assert "expected=tests/poly/before.txt" in runner
    assert 'cmp "$expected" build/poly/observed.txt' in runner
