# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Generate finite public-API probe inputs and the complete application UI registry."""

from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]

# UI roots added by upstream merges after the H1 inputs were frozen. They
# load through the UI manifest's resource gate, but the frozen inputs, whose
# hash the recorded oracles pin, gain no cases for them.
POST_H1_ROOTS = frozenset({"skychart/fu_obslist.lfm"})


def set_value(prop: str, value: object) -> dict[str, object]:
    return {"op": "set", "property": prop, "value": str(value)}


def snapshot(label: str, *, read: bool = False) -> dict[str, object]:
    return {"op": "snapshot", "label": label, "read_value": read}


def fixture(kind: str, *steps: dict[str, object]) -> dict[str, object]:
    return {"kind": kind, "steps": list(steps)}


def resources() -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    forms, controls = [], []
    for directory in ("skychart", "varobs"):
        for path in sorted((ROOT / directory).glob("*.lfm")):
            if not path.resolve().is_relative_to(ROOT.resolve()):
                raise ValueError("UI resource escapes checkout")
            raw = path.read_bytes()
            text = raw.decode("latin1")
            match = re.match(r"\s*(?:object|inherited)\s+(\w+):\s*(\w+)", text)
            if match is None:
                raise ValueError(f"Invalid form root: {path}")
            pascal = path.with_suffix(".pas")
            if not pascal.resolve().is_relative_to(ROOT.resolve()):
                raise ValueError("UI declaration escapes checkout")
            source = pascal.read_bytes().decode("latin1")
            unit = re.search(r"(?im)^\s*unit\s+(\w+)\s*;", source)
            ancestor = re.search(r"(?i)\b" + match[2] + r"\s*=\s*class\s*\(\s*(\w+)\s*\)", source)
            if unit is None or ancestor is None or ancestor[1] not in {"TForm", "TFrame"}:
                raise ValueError(f"Unsupported form declaration: {path}")
            relative = path.relative_to(ROOT).as_posix()
            forms.append(
                {
                    "path": relative,
                    "instance": match[1],
                    "class": match[2],
                    "unit": unit[1],
                    "ancestor": ancestor[1],
                    "minimum_components": len(
                        re.findall(r"(?m)^\s*(?:object|inherited|inline)\s+\w+:\s*\w+", text)
                    )
                    - 1,
                    "sha256": hashlib.sha256(raw).hexdigest(),
                }
            )
            active: dict[str, Any] | None = None
            indent = 0
            for line in text.splitlines():
                item = re.match(
                    r"^(\s*)(?:object|inherited) (\w+): (TLongEdit|TFloatEdit|TMouseUpDown)\s*$",
                    line,
                )
                if item:
                    if active is not None:
                        raise ValueError("Unexpected nested numeric control")
                    indent = len(item[1])
                    active = {"resource": relative, "name": item[2], "kind": item[3], "setup": []}
                    controls.append(active)
                elif active is not None:
                    if line == " " * indent + "end":
                        active = None
                        continue
                    prop = re.match(r"^" + " " * (indent + 2) + r"(\w+) = (.+)$", line)
                    if prop and prop[1] in {
                        "MinValue",
                        "MaxValue",
                        "Value",
                        "Decimals",
                        "Digits",
                        "NumericType",
                        "Tag",
                        "ReadOnly",
                        "Enabled",
                        "MaxLength",
                        "Min",
                        "Max",
                        "Position",
                        "Increment",
                        "Wrap",
                        "Thousands",
                        "ArrowKeys",
                    }:
                        active["setup"].append(set_value(prop[1], prop[2]))
    if len(forms) != 71 or len(controls) != 187:
        raise ValueError(f"Incomplete UI inventory: {len(forms)} roots/{len(controls)} controls")
    return forms, controls


def generate() -> tuple[dict[str, Any], dict[str, Any], str, str]:
    forms, controls = resources()
    cases: list[dict[str, Any]] = []
    sequence: dict[str, int] = {}

    def add(family: str, locale: str, *fixtures: dict[str, object]) -> None:
        sequence[family] = sequence.get(family, 0) + 1
        cases.append(
            {
                "id": f"H1/{family}/{locale}/{sequence[family]:04d}",
                "locale": locale,
                "fixtures": list(fixtures),
            }
        )

    parse = [
        "",
        " ",
        "0",
        "00",
        "+1",
        "-1",
        "-0",
        "1.25",
        "1,25",
        " 1",
        "1 ",
        "-",
        "+",
        ".",
        "abc",
        "--1",
        "1..2",
        "1,234.5",
        "1.234,5",
        "1e3",
        "1E-3",
        "$FF",
    ]
    for locale in ("A", "B"):
        for kind in ("TRightEdit", "TLongEdit", "TFloatEdit"):
            add(
                "construct",
                locale,
                fixture(kind, snapshot("constructed", read=kind != "TRightEdit")),
            )
        for kind in ("TLongEdit", "TFloatEdit"):
            for text in parse:
                add(
                    "parse",
                    locale,
                    fixture(
                        kind,
                        set_value("Text", text),
                        snapshot("before"),
                        snapshot("read", read=True),
                    ),
                    fixture(kind, set_value("AsString", text), snapshot("string-write", read=True)),
                )
            values = (
                [-1, 0, 1, -2147483648, 2147483647]
                if kind == "TLongEdit"
                else [-1, 0, 1, 6.5, 59.99, 180.25, 2000, 2000.5]
            )
            for value in values:
                add(
                    "writes",
                    locale,
                    fixture(
                        kind,
                        set_value("Value", value),
                        snapshot("first"),
                        set_value("Value", value),
                        snapshot("second", read=True),
                    ),
                )
            for lo, hi in [(0, 0), (5, 5), (10, 1)]:
                for value in (0, 5, 11):
                    branches = []
                    for prop in ("Text", "AsString", "Value"):
                        branches.append(
                            fixture(
                                kind,
                                set_value("MinValue", lo),
                                set_value("MaxValue", hi),
                                set_value(prop, value),
                                snapshot(prop, read=True),
                            )
                        )
                    add("range", locale, *branches)
            operations: list[dict[str, object]] = [
                {"op": "get", "property": "Value"},
                {"op": "get", "property": "AsString"},
                set_value("MaxValue", 10),
                set_value("MinValue", 10),
                set_value("MinValue", 0),
            ]
            if kind == "TFloatEdit":
                operations += [
                    set_value("Decimals", 2),
                    set_value("Digits", 5),
                    set_value("NumericType", "ntFixed"),
                    set_value("Decimals", 1),
                    set_value("Digits", 12),
                    set_value("NumericType", "ntGeneral"),
                ]
            for action in operations:
                for read in (False, True):
                    steps = [set_value("Value", 7), set_value("Text", "42")]
                    if read:
                        steps.append({"op": "get", "property": "Value"})
                    add(
                        "retained",
                        locale,
                        fixture(kind, *steps, snapshot("before"), action, snapshot("after")),
                    )
            limits = ["2147483648", "-2147483649", "9" * 256, "0xFF"]
            if kind == "TFloatEdit":
                limits += [
                    "1e4932",
                    "1e4933",
                    "1e-4932",
                    "1e-4933",
                    "9007199254740993",
                    "1.2345678901234567890123456789",
                ]
            for text in limits:
                add(
                    "limits",
                    locale,
                    fixture(kind, set_value("Text", text), snapshot("read", read=True)),
                    fixture(kind, set_value("AsString", text), snapshot("string-write", read=True)),
                )
            for first in (False, True):
                steps = [set_value("MinValue", 1), set_value("MaxValue", 10)]
                steps = (
                    [set_value("Value", 20), *steps] if first else [*steps, set_value("Value", 20)]
                )
                add(
                    "ordering",
                    locale,
                    fixture(
                        kind, *steps, snapshot("before-read"), snapshot("after-read", read=True)
                    ),
                )
            add(
                "events",
                locale,
                fixture(
                    kind,
                    set_value("Text", "12"),
                    snapshot("text1"),
                    set_value("Text", "12"),
                    snapshot("text2"),
                    set_value("Value", 12),
                    snapshot("value1"),
                    set_value("Value", 12),
                    snapshot("value2", read=True),
                ),
            )
            for state in ("normal", "ReadOnly", "disabled"):
                branches = []
                for length in (0, 2, 4, 12):
                    for prop, requested_value in [
                        ("Text", "1234567890123"),
                        ("Value", 1234567890 if kind == "TLongEdit" else 1234567890123),
                    ]:
                        setup = [set_value("MaxLength", length)]
                        if state == "ReadOnly":
                            setup.append(set_value("ReadOnly", "True"))
                        if state == "disabled":
                            setup.append(set_value("Enabled", "False"))
                        branches.append(
                            fixture(
                                kind,
                                *setup,
                                set_value(prop, requested_value),
                                snapshot("state", read=True),
                            )
                        )
                add("state", locale, *branches)
            view_names = (
                ["AsInteger", "AsWord", "AsByte"]
                if kind == "TLongEdit"
                else ["AsDouble", "AsSingle", "AsReal"]
            )
            boundaries: list[list[int | str]] = (
                [[-32769, -32768, 32767, 32768], [-1, 0, 65535, 65536], [-1, 0, 255, 256]]
                if kind == "TLongEdit"
                else [
                    ["1.6e308", "-1.6e308", "1.8e308", "-1.8e308"],
                    ["3.3e38", "-3.3e38", "3.5e38", "-3.5e38"],
                    ["1.6e38", "-1.6e38", "1.8e38", "-1.8e38"],
                ]
            )
            branches = []
            for view, bounds in zip(view_names, boundaries, strict=True):
                for text in ("", "-"):
                    for read in (False, True):
                        steps = [set_value("Value", 7), set_value("Text", text)]
                        if read:
                            steps.append({"op": "get", "property": "Value"})
                        branches.append(
                            fixture(kind, *steps, {"op": "get", "property": view}, snapshot(view))
                        )
                for boundary_value in bounds:
                    branches.append(
                        fixture(
                            kind,
                            set_value("Text", boundary_value),
                            {"op": "get", "property": view},
                            snapshot(view),
                        )
                    )
                for value in [0, 1] if view in {"AsWord", "AsByte"} else [-1, 0, 1]:
                    branches.append(
                        fixture(
                            kind,
                            set_value("MinValue", 1),
                            set_value("MaxValue", 5),
                            set_value(view, value),
                            snapshot(view),
                        )
                    )
            add("views", locale, *branches)
        formats = [
            ("ntGeneral", 1, 12, 1.25),
            ("ntGeneral", 2, 12, 6.5),
            ("ntGeneral", 1, 1, 6.5),
            ("ntGeneral", 1, 2, 123.45),
            ("ntGeneral", 1, 5, 2000.5),
            ("ntGeneral", 1, 7, 123456789.25),
            ("ntGeneral", 1, 8, 0.0000001),
            ("ntFixed", 0, 12, -2.5),
            ("ntFixed", 0, 12, 12.5),
            ("ntFixed", 1, 12, 59.99),
            ("ntFixed", 2, 12, -1.25),
            ("ntFixed", 1, 5, 2453767.5),
            ("ntExponent", 1, 12, 2000.5),
            ("ntFixed", 4, 12, 1.25),
        ]
        for style, decimals, digits, value in formats:
            add(
                "format",
                locale,
                fixture(
                    "TFloatEdit",
                    set_value("NumericType", style),
                    set_value("Decimals", decimals),
                    set_value("Digits", digits),
                    set_value("Value", value),
                    snapshot("formatted", read=True),
                ),
            )
        for decimals in (0, 1, 2, 4):
            add(
                "format",
                locale,
                fixture(
                    "TFloatEdit",
                    set_value("NumericType", "ntFixed"),
                    set_value("Decimals", 1 if decimals == 0 else 0),
                    set_value("Text", "-0"),
                    {"op": "get", "property": "Value"},
                    set_value("Decimals", decimals),
                    snapshot("negative-zero"),
                ),
            )
        for first in (False, True):
            steps = [set_value("NumericType", "ntFixed"), set_value("Decimals", 2)]
            steps = (
                [set_value("Value", 1.25), *steps] if first else [*steps, set_value("Value", 1.25)]
            )
            add(
                "ordering",
                locale,
                fixture("TFloatEdit", *steps, snapshot("format-order", read=True)),
            )
        for form in forms:
            if form["path"] in POST_H1_ROOTS:
                continue
            add(
                "forms",
                locale,
                {"kind": "resource-root", "resource": form["path"], "steps": [snapshot("loaded")]},
            )
        for control in controls:
            add(
                "resources",
                locale,
                {
                    "kind": "resource-control",
                    "resource": control["resource"],
                    "name": control["name"],
                    "steps": [snapshot("loaded", read=control["kind"] != "TMouseUpDown")],
                },
            )
        add("mouse-construction", locale, fixture("TMouseUpDown", snapshot("constructed")))
        for position, increment, wrap, delta in [
            (5, 1, False, -240),
            (5, 1, False, -1),
            (5, 1, False, 0),
            (5, 1, False, 1),
            (5, 1, False, 240),
            (10, 1, False, 120),
            (0, 1, False, -120),
            (9, 3, True, 120),
            (1, 3, True, -120),
            (10, 15, True, 120),
            (0, 15, True, -120),
            (5, 0, False, 120),
        ]:
            add(
                "mouse-wheel",
                locale,
                fixture(
                    "TMouseUpDown",
                    set_value("Min", 0),
                    set_value("Max", 10),
                    set_value("Position", position),
                    set_value("Increment", increment),
                    set_value("Wrap", str(wrap)),
                    snapshot("before"),
                    {"op": "wheel", "delta": delta},
                    snapshot("after"),
                ),
            )
        for variant in ("disabled", "hidden", "Thousands", "ArrowKeys", "Shift", "Ctrl"):
            steps = [set_value("Min", 0), set_value("Max", 10), set_value("Position", 5)]
            if variant in {"Thousands", "ArrowKeys"}:
                steps.append({"op": "associate"})
            if variant == "disabled":
                steps.append(set_value("Enabled", "False"))
            if variant == "hidden":
                steps.append(set_value("Visible", "False"))
            if variant == "Thousands":
                steps.append(set_value("Thousands", "True"))
            if variant == "ArrowKeys":
                steps.append(set_value("ArrowKeys", "False"))
            add(
                "mouse-state",
                locale,
                fixture(
                    "TMouseUpDown",
                    *steps,
                    {"op": "wheel", "delta": 120, "shift": variant},
                    snapshot("after"),
                ),
            )
    for kind in ("TLongEdit", "TFloatEdit"):
        for control in [c for c in controls if c["kind"] == kind]:
            props = {s["property"]: s["value"] for s in control["setup"]}
            resource_lo, resource_hi = (
                float(props.get("MinValue", "0")),
                float(props.get("MaxValue", "0")),
            )
            step = 1 if kind == "TLongEdit" else 0.001
            values = (
                [-1, 0, 1, 5, 11]
                if resource_lo == resource_hi
                else [
                    resource_lo - step,
                    resource_lo,
                    (resource_lo + resource_hi) // 2
                    if kind == "TLongEdit"
                    else (resource_lo + resource_hi) / 2,
                    resource_hi,
                    resource_hi + step,
                ]
            )
            for value in values:
                value = int(value) if kind == "TLongEdit" else value
                branches = [
                    fixture(
                        kind, *control["setup"], set_value(prop, value), snapshot(prop, read=True)
                    )
                    for prop in ("Value", "Text", "AsString")
                ]
                add("used-range", "A", *branches)
    for control in [c for c in controls if c["kind"] == "TMouseUpDown"]:
        props = {s["property"]: s["value"] for s in control["setup"]}
        for delta in (-120, 120):
            endpoint = props.get("Min", "0") if delta < 0 else props.get("Max", "100")
            add(
                "mouse-range",
                "A",
                fixture(
                    "TMouseUpDown",
                    *control["setup"],
                    set_value("Position", endpoint),
                    snapshot("before"),
                    {"op": "wheel", "delta": delta},
                    snapshot("after"),
                ),
            )
    for delta in (-120, 120):
        for handled in (False, True):
            for permission in ("allow", "veto", "set7-veto"):
                add(
                    "mouse-permission",
                    "A",
                    fixture(
                        "TMouseUpDown",
                        set_value("Min", 0),
                        set_value("Max", 10),
                        set_value("Position", 5),
                        {
                            "op": "wheel",
                            "delta": delta,
                            "handled": handled,
                            "permission": permission,
                        },
                        snapshot("after"),
                    ),
                )
    if len(cases) != 1695 or len({c["id"] for c in cases}) != 1695:
        raise ValueError(f"Unexpected finite probe count: {len(cases)}")
    original = [
        "skychart/component/enhedits/enhedits.pas",
        "skychart/component/enhedits/enhedit.pas",
        "skychart/component/radec/cu_radec.pas",
    ]
    existing = ROOT / "tests/edits/inputs.json"
    if existing.exists():
        identities = json.loads(existing.read_text())["original_sources"]
        if [row["path"] for row in identities] != original or not all(
            re.fullmatch(r"[0-9a-f]{64}", row["sha256"]) for row in identities
        ):
            raise ValueError("Invalid frozen original source identities")
    else:
        identities = [
            {"path": s, "sha256": hashlib.sha256((ROOT / s).read_bytes()).hexdigest()}
            for s in original
        ]
    document = {
        "schema_version": 1,
        "revision": "H1",
        "planned": len(cases),
        "original_sources": identities,
        "controls": controls,
        "families": sequence,
        "cases": cases,
    }
    units = ",\n  ".join(sorted({f["unit"] for f in forms}))
    registry = "\n".join(f"  RegisterUI('{f['path']}', {f['unit']}.{f['class']});" for f in forms)
    return document, {"schema_version": 1, "forms": forms}, units, registry


def main() -> None:
    document, ui, units, registry = generate()
    out = ROOT / "tests/edits"
    out.mkdir(parents=True, exist_ok=True)
    (out / "inputs.json").write_text(json.dumps(document, separators=(",", ":")) + "\n")
    (out / "ui-manifest.json").write_text(json.dumps(ui, indent=2) + "\n")
    for name, body in [("ui-units.inc", units), ("ui-registry.inc", registry)]:
        (out / name).write_text(
            "{ SPDX-License-Identifier: GPL-3.0-or-later }\n"
            "{ SPDX-FileCopyrightText: 2026 catoastro contributors }\n" + body + "\n"
        )
    print(
        f"PASS: {document['planned']} explicit edit probes; "
        f"{len(ui['forms'])} UI roots; {len(document['controls'])} direct controls"
    )


if __name__ == "__main__":
    main()
