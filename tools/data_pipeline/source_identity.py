# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Read build-tool HTTP identity from the application's sole branding unit."""

from __future__ import annotations

import re
from pathlib import Path


def product_user_agent(unit: Path | None = None) -> str:
    path = (
        unit
        if unit is not None
        else Path(__file__).resolve().parents[2] / "skychart/cu_branding.pas"
    )
    if path.is_symlink() or not path.is_file() or not 0 < path.stat().st_size <= 65536:
        raise ValueError("missing, linked or oversized canonical identity unit")
    values: dict[str, str] = {}
    for name, value in re.findall(
        r"^\s*(ProductName|ProductVersion)\s*=\s*'([^'\r\n]*)';\s*$",
        path.read_text(encoding="utf-8"),
        re.MULTILINE,
    ):
        if name in values:
            raise ValueError("ambiguous canonical HTTP identity")
        values[name] = value
    if (
        set(values) != {"ProductName", "ProductVersion"}
        or re.fullmatch(r"[A-Za-z][A-Za-z0-9._-]{0,63}", values["ProductName"]) is None
        or re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:-[A-Za-z0-9.-]+)?", values["ProductVersion"])
        is None
    ):
        raise ValueError("missing or unsafe canonical HTTP identity")
    return values["ProductName"] + "/" + values["ProductVersion"]
