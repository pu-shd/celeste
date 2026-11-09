# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Recognize the explicit grant in two immutable GPL3 SCAMP imports only."""

from __future__ import annotations

import hashlib

INPUTS = {
    "skychart/library/wcs/" + name: digest
    for name, digest in {
        "poly.c": "401d9bfcc8f63ad6b940566a976da44f77f5fd2d3cfdf181833fd98ab2972e9e",
        "poly.h": "07900bc21b4dd014ea8657c17713afef612b7f97c7ef726a9243699e472f709f",
    }.items()
}

RAW = "GPL-3.0-or-later AND (GPL-1.0-or-later AND GPL-3.0-or-later AND LGPL-3.0-or-later)"


def resolve(path: str, content: bytes, expression: str | None) -> dict[str, str] | None:
    digest = hashlib.sha256(content).hexdigest()
    if path not in INPUTS or digest != INPUTS[path] or expression != RAW:
        return None
    return {
        "path": path,
        "sha256": digest,
        "raw_expression": RAW,
        "effective_expression": "GPL-3.0-or-later",
        "authorization": "T8.4 explicitly GPL3-or-later SCAMP replacement",
        "provenance": "docs/provenance/poly.md",
    }
