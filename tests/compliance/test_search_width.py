# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""The SwiftUI search box in the macOS toolbar is wide enough for object names."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_search_box_is_twice_its_former_width() -> None:
    source = (ROOT / "skychart/pu_main.pas").read_text(encoding="utf-8", errors="replace")
    match = re.search(r"CreateSwiftToolbarControls\(.*?DoScaleX\((\d+)\)", source, re.S)
    assert match and int(match.group(1)) == 340
