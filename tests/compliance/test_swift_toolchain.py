# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""The Swift sources must build with the build VM's toolchain."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCES = sorted((ROOT / "skychart/macos").glob("*.swift"))

# SwiftUI attributes and declarations that expand through the SwiftUIMacros
# plugin, which the build VM's command-line toolchain does not ship.
MACROS = re.compile(r"@(State|Observable|Entry|Previewable)\b|#Preview\b")


def test_swift_sources_use_no_swiftui_macros() -> None:
    """@State compiled with Xcode but failed in the build VM with "plugin for
    module 'SwiftUIMacros' not found"; view state lives on the models."""
    assert SOURCES
    for source in SOURCES:
        for number, line in enumerate(source.read_text(encoding="utf-8").splitlines(), 1):
            code = line.split("//", 1)[0]
            assert not MACROS.search(code), f"{source.name}:{number}: {line.strip()}"
