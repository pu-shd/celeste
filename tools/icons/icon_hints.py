# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Find the English tooltip and menu text for each theme icon index.

The main window loads the theme icons into image lists by index. Controls pick an
icon through ``ImageIndex`` in ``pu_main.lfm`` or ``fu_chart.lfm``, through code in
``pu_main.pas``, or through ``GetBitmap``. Their text comes from resource strings in
``u_translation.pas``. Text set in code replaces text stored in the form file.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import defaultdict
from collections.abc import Iterable
from dataclasses import dataclass, field
from pathlib import Path

ICON_COUNT = 136
FORMS = ("pu_main.lfm", "fu_chart.lfm")
SOURCES = ("pu_main.pas", "fu_chart.pas")
# ``switchstars.ImageIndex := 117 + sc.plot.cfgplot.starplot`` picks one of three
# star drawing modes, so the base index covers the next two icons as well.
OFFSET_EXPRESSIONS = {"sc.plot.cfgplot.starplot": 3}
SILENT_TOKENS = {"accel", "crlf", "blank"}

_STRING = r"'(?:[^']|'')*'"
_RESOURCE = re.compile(rf"^\s*(rs\w+)\s*=\s*((?:{_STRING}\s*\+?\s*)+);", re.M | re.I)
_OBJECT = re.compile(r"(?:object|inherited)\s+(\w+)\s*:\s*(\w+)")
_PROPERTY = re.compile(r"(Caption|Hint|ImageIndex|Action)\s*=\s*(.*)")
_ASSIGN_TEXT = re.compile(r"\b(\w+)\.(Hint|Caption)\s*:=\s*([^;]+);")
_ASSIGN_INDEX = re.compile(r"\b(\w+)\.ImageIndex\s*:=\s*(\d+)(?:\s*\+\s*([\w.]+))?")
_GET_BITMAP = re.compile(r"GetBitmap\((\d+),\s*\w+\);\s*(\w+)\.(?:Glyph|Picture)\.Assign")
_OTHER_CONTROL = re.compile(r"AddOtherControl\((\w+),\s*(\w+),[^;]*?(\d+)\);", re.S)
_FORMAT = re.compile(r"^\s*Format\(\s*(\w+)\s*,")


@dataclass
class FormObject:
    name: str
    props: dict[str, str] = field(default_factory=dict)


def _unquote(literal: str) -> str:
    return literal[1:-1].replace("''", "'")


def load_resource_strings(path: Path) -> dict[str, str]:
    text = path.read_text(encoding="utf-8", errors="replace")
    return {
        m.group(1).lower(): "".join(_unquote(s) for s in re.findall(_STRING, m.group(2)))
        for m in _RESOURCE.finditer(text)
    }


def resolve(expr: str, strings: dict[str, str]) -> str | None:
    """Return the English text of a Pascal string expression, or None if unknown."""
    fmt = _FORMAT.match(expr)
    if fmt:
        inner = resolve(fmt.group(1), strings)
        return None if inner is None else inner.replace("%s", "<object>")
    parts: list[str] = []
    for token in re.findall(rf"{_STRING}|\w+", expr):
        low = token.lower()
        if token.startswith("'"):
            parts.append(_unquote(token))
        elif low in strings:
            parts.append(strings[low])
        elif low == "ellipsis":
            parts.append("…")
        elif low not in SILENT_TOKENS:
            return None
    return "".join(parts)


def load_forms(directory: Path) -> dict[str, FormObject]:
    objects: dict[str, FormObject] = {}
    for form in FORMS:
        stack: list[FormObject] = []
        for raw in (directory / form).read_text(encoding="utf-8").splitlines():
            line = raw.strip()
            if m := _OBJECT.match(line):
                stack.append(FormObject(m.group(1)))
                objects[m.group(1)] = stack[-1]
            elif line == "end" and stack:
                stack.pop()
            elif (m := _PROPERTY.match(line)) and stack:
                stack[-1].props[m.group(1)] = m.group(2).strip().strip("'")
    return objects


def _split(text: str) -> list[str]:
    # LCL hints use "short|long"; both halves can appear as tooltips.
    return [part.replace("&", "").strip() for part in text.split("|")]


def icon_text(root: Path) -> dict[int, list[str]]:
    """Map each icon index to the distinct English texts shown for it."""
    src = root / "skychart"
    strings = load_resource_strings(src / "u_translation.pas")
    objects = load_forms(src)
    code = "\n".join((src / name).read_text(encoding="utf-8", errors="replace") for name in SOURCES)

    users: dict[int, list[str]] = defaultdict(list)
    extra: dict[int, list[str]] = defaultdict(list)
    for form_obj in objects.values():
        stored_index = form_obj.props.get("ImageIndex", "")
        if stored_index.isdigit():
            users[int(stored_index)].append(form_obj.name)
    for m in _ASSIGN_INDEX.finditer(code):
        span = OFFSET_EXPRESSIONS.get(m.group(3), 1) if m.group(3) else 1
        for index in range(int(m.group(2)), int(m.group(2)) + span):
            users[index].append(m.group(1))
    for m in _GET_BITMAP.finditer(code):
        users[int(m.group(1))].append(m.group(2))
    for m in _OTHER_CONTROL.finditer(code):
        text = resolve(m.group(2), strings)
        if text:
            extra[int(m.group(3))].append(text)

    assigned: dict[tuple[str, str], list[str]] = defaultdict(list)
    for m in _ASSIGN_TEXT.finditer(code):
        text = resolve(m.group(3), strings)
        if text:
            assigned[(m.group(1), m.group(2))].append(text)

    result: dict[int, list[str]] = {}
    for index in range(ICON_COUNT):
        texts: list[str] = []
        for name in dict.fromkeys(users.get(index, [])):
            obj = objects.get(name)
            targets = [name] + ([obj.props["Action"]] if obj and "Action" in obj.props else [])
            for prop in ("Hint", "Caption"):
                from_code = [t for target in targets for t in assigned.get((target, prop), [])]
                if from_code:
                    texts += from_code
                    continue
                for target in targets:
                    stored = objects[target].props.get(prop) if target in objects else None
                    if stored and stored != target:
                        texts.append(stored)
        texts += extra.get(index, [])
        result[index] = _dedupe(part for text in texts for part in _split(text))
    return result


def _dedupe(texts: Iterable[str]) -> list[str]:
    seen: dict[str, str] = {}
    for text in texts:
        key = text.lower().rstrip("…. ")
        if key and key not in seen:
            seen[key] = text
    return list(seen.values())


def tooltip_cell(texts: list[str]) -> str:
    return " / ".join(texts) if texts else "—"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    args = parser.parse_args(argv)
    data = icon_text(args.root)
    json.dump({str(k): v for k, v in data.items()}, sys.stdout, indent=1, ensure_ascii=False)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
