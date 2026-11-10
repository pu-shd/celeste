# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Generate product-only PO overlays; preserve upstream files and credit headers."""

from __future__ import annotations

import ast
import json
import re
from pathlib import Path

PRODUCT_IDS = frozenset(
    {
        "u_translation.rsskycharts",
        "u_translation.rsskycharthome",
        "u_translation.rsskycharticon",
        "u_translation.rsdirectorynot2",
        "u_translation.rssampisamessa",
        "u_translation.rsanewversiono",
    }
)
TOKEN = "@PRODUCT_NAME@"


def parse_entries(text: str) -> list[dict[str, str]]:
    entries: list[dict[str, str]] = []
    for block in re.split(r"\n\s*\n", text):
        entry: dict[str, str] = {"comments": ""}
        current = ""
        for line in block.splitlines():
            line = line.strip()
            if line.startswith("#"):
                entry["comments"] += line + "\n"
            elif line.startswith(("msgid ", "msgstr ", "msgctxt ")):
                current, quoted = line.split(" ", 1)
                try:
                    value = ast.literal_eval(quoted)
                except (ValueError, SyntaxError) as error:
                    raise ValueError("malformed PO string") from error
                if not isinstance(value, str):
                    raise ValueError("PO value is not text")
                entry[current] = value
            elif line.startswith('"') and current:
                try:
                    value = ast.literal_eval(line)
                except (ValueError, SyntaxError) as error:
                    raise ValueError("malformed PO continuation") from error
                if not isinstance(value, str):
                    raise ValueError("PO continuation is not text")
                entry[current] += value
            elif line:
                # Unrelated plural entries are not used by these six resources.
                current = ""
        if "msgid" in entry:
            entries.append(entry)
    return entries


def product_template(text: str) -> str:
    return re.sub("Cartes du Ciel|Sky Charts|SkyChart", TOKEN, text, flags=re.IGNORECASE)


def overlay_text(original: str, *, use_translation: bool = False) -> str:
    result = [
        "# SPDX-License-Identifier: GPL-3.0-or-later",
        "# SPDX-FileCopyrightText: Patrick Chevalley and contributors",
        "# SPDX-FileCopyrightText: 2026 NavCeleste contributors",
        "# Product-name overlay; original PO is unchanged.",
        "# Translator headers below are retained as attribution.",
    ]
    for entry in parse_entries(original):
        identifier = next((name for name in PRODUCT_IDS if name in entry["comments"]), None)
        if entry["msgid"] == "":
            result.extend(
                [
                    entry["comments"].rstrip(),
                    'msgid ""',
                    "msgstr " + json.dumps(entry.get("msgstr", ""), ensure_ascii=False),
                    "",
                ]
            )
        elif identifier:
            value = entry.get("msgstr", "") if use_translation else ""
            value = value or entry["msgid"]
            value = product_template(value)
            if identifier == "u_translation.rsskycharts":
                value = TOKEN
            elif TOKEN not in value:
                # A localized old product title cannot be reliably identified.
                value = product_template(entry["msgid"])
            result.extend(
                [
                    entry["comments"].rstrip(),
                    "msgid " + json.dumps(entry["msgid"], ensure_ascii=False),
                    "msgstr " + json.dumps(value, ensure_ascii=False),
                    "",
                ]
            )
    return "\n".join(result).rstrip() + "\n"


def generate(root: Path) -> int:
    manifest = json.loads((root / "data/PROVENANCE.json").read_text())
    approved = {
        row["source_path"]
        for row in manifest["files"]
        if row["review"] == "approved" and row["license"] == "GPL-2.0-or-later"
    }
    count = 0
    output = root / "branding/po"
    output.mkdir(parents=True, exist_ok=True)
    for source in sorted((root / "tools/data/language").glob("skychart.*.po")):
        relative = source.relative_to(root).as_posix()
        (output / source.name).write_text(
            overlay_text(source.read_text(), use_translation=relative in approved)
        )
        (output / (source.name + ".license")).write_text(
            "SPDX-License-Identifier: GPL-3.0-or-later\n"
            "SPDX-FileCopyrightText: Patrick Chevalley and contributors\n"
            "SPDX-FileCopyrightText: 2026 NavCeleste contributors\n"
        )
        count += 1
    return count


if __name__ == "__main__":
    print("PASS: generated", generate(Path.cwd()), "product-only PO overlays")
