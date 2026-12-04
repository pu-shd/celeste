# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Read and update the SF Symbols icon map in docs/specs/sf-symbols-icon-map.md.

The table's SF Symbol, fit, purpose and note columns are written by hand. The
tooltip column comes from ``icon_hints``; run with ``--write`` to refresh it.
"""

from __future__ import annotations

import argparse
import re
from dataclasses import dataclass, replace
from pathlib import Path

from tools.icons.icon_hints import ICON_COUNT, icon_text, tooltip_cell

ROOT = Path(__file__).resolve().parents[2]
MAP_PATH = ROOT / "docs" / "specs" / "sf-symbols-icon-map.md"
NAMES_PATH = ROOT / "tools" / "data" / "Themes" / "src" / "corrispondenze.txt"
FITS = ("Exact", "Close", "Custom", "Not needed")
_ROW = re.compile(r"^\| (\d+) \|")
NONE = "—"


@dataclass(frozen=True)
class Row:
    index: int
    theme: str
    purpose: str
    tooltip: str
    symbol: str | None
    min_macos: str | None
    fit: str
    note: str

    def render(self) -> str:
        cells = [
            str(self.index),
            f"`{self.theme}`",
            self.purpose,
            self.tooltip,
            f"`{self.symbol}`" if self.symbol else NONE,
            self.min_macos or NONE,
            self.fit,
            self.note,
        ]
        return "| " + " | ".join(cells) + " |"


def parse_row(line: str) -> Row:
    cells = [c.strip() for c in line.strip().strip("|").split("|")]
    if len(cells) != 8:
        raise ValueError(f"expected 8 cells: {line!r}")
    symbol = cells[4].strip("`")
    return Row(
        index=int(cells[0]),
        theme=cells[1].strip("`"),
        purpose=cells[2],
        tooltip=cells[3],
        symbol=None if symbol == NONE else symbol,
        min_macos=None if cells[5] == NONE else cells[5],
        fit=cells[6],
        note=cells[7],
    )


def load_rows(path: Path = MAP_PATH) -> list[Row]:
    return [parse_row(line) for line in path.read_text().splitlines() if _ROW.match(line)]


def theme_names(path: Path = NAMES_PATH) -> dict[int, str]:
    names: dict[int, str] = {}
    for line in path.read_text().splitlines():
        key, _, name = line.partition("\t")
        if key.startswith("i") and name:
            names[int(key[1:])] = name.strip()
    return names


def refresh_tooltips(root: Path = ROOT, path: Path = MAP_PATH) -> bool:
    """Rewrite the tooltip column from the source; return True if the file changed."""
    texts = icon_text(root)
    old = path.read_text()
    lines = []
    for line in old.splitlines():
        if _ROW.match(line):
            row = parse_row(line)
            line = replace(row, tooltip=tooltip_cell(texts[row.index])).render()
        lines.append(line)
    new = "\n".join(lines) + "\n"
    if new != old:
        path.write_text(new)
    return new != old


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="refresh the tooltip column")
    args = parser.parse_args(argv)
    rows = load_rows()
    assert [r.index for r in rows] == list(range(ICON_COUNT))
    if args.write:
        print("updated" if refresh_tooltips() else "unchanged")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
