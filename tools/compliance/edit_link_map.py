# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Fail closed unless a link map contains the replacement and no retired edit unit."""

from __future__ import annotations

import argparse
import re
from pathlib import Path


def check(path: Path) -> None:
    text = path.read_text(errors="strict").lower()
    if re.search(r"(?<![a-z0-9])enhedits?(?![a-z0-9])", text):
        raise ValueError(f"retired edit unit linked: {path}")
    if not re.search(r"(?<![a-z0-9])cdcedits[.$_]", text):
        raise ValueError(f"missing replacement edit unit in link map: {path}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("maps", type=Path, nargs="+")
    args = parser.parse_args()
    try:
        for path in args.maps:
            check(path)
            print(f"PASS: replacement edits linked, retired units absent: {path}")
    except (OSError, UnicodeError, ValueError) as error:
        print(f"FAILED: {error}")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
