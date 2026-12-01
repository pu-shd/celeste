# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Write the icon generator's input list from the reviewed theme inventory."""

import json
import re
from pathlib import Path

INDEX = "tools/data/Themes/src/corrispondenze.txt"


def render(manifest: Path) -> str:
    icons: dict[str, str] = {}
    for row in json.loads(manifest.read_text())["files"]:
        number, name = Path(row["path"]).stem, Path(row["svg"]).stem
        if not re.fullmatch(r"i[0-9]+", number) or not re.fullmatch(r"[A-Za-z0-9_-]+", name):
            raise ValueError("unsafe icon identifier in theme inventory")
        if icons.setdefault(number, name) != name:
            raise ValueError(f"inconsistent SVG names for {number}")
    if not icons:
        raise ValueError("theme inventory has no icons")
    return "".join(f"{number}\t{name}\n" for number, name in sorted(icons.items()))


if __name__ == "__main__":
    Path(INDEX).write_text(render(Path("data/themes.json")))
