"""Structural Apple ld map checks and forbidden dynamic-library inventory.

This command fails on forbidden code, missing maps, or unparsed input. During
license remediation its failure is expected evidence, never a release approval.
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any

from cartes.fsutil import atomic_write_json, sha256_file

UNITS = (
    "iphtml",
    "ipmsg",
    "iputils",
    "ipfilebroker",
    "libxmlparser",
    "libxmlcomps",
    "mwfixedrecsort",
    "mwcompfrom",
    "mrecsort",
    "enhedits",
    "enhedit",
    "libmysql",
    "pasmysql",
    "u_grappavar",
)
_FORBIDDEN = re.compile(
    r"(?<![a-z0-9])(?:" + "|".join(UNITS) + r")(?![a-z0-9])|tiphtml[a-z0-9_]*|(?<![a-z0-9])sofa_",
    re.IGNORECASE,
)
_OBJECT = re.compile(r"^\[\s*([0-9]+)\]\s+(.+)$")
_SYMBOL = re.compile(r"^0x[0-9a-fA-F]+\s+0x[0-9a-fA-F]+\s+\[\s*[0-9]+\]\s+(.+)$")
_FORBIDDEN_FILES = {"libgetdss.dylib", "libplan404.dylib"}
REQUIRED = (
    "cdc.map",
    "varobs.map",
    "catgen.map",
    "libcdcwcs.dylib.map",
    "libchealpix.dylib.map",
    "libcalceph.dylib.map",
    "libcrypto.3.dylib.map",
    "libssl.3.dylib.map",
    "libjpeg.9.dylib.map",
    "libpng16.16.dylib.map",
    "xplanet.map",
)


def inspect(path: Path) -> dict[str, Any]:
    text = path.read_text(encoding="utf-8", errors="strict")
    errors: list[str] = []
    architectures = re.findall(r"^# Arch: (.+)$", text, re.MULTILINE)
    if architectures != ["arm64"]:
        errors.append("map must declare exactly one arm64 architecture")
    if len(re.findall(r"^# Path: .+$", text, re.MULTILINE)) != 1:
        errors.append("missing or duplicate linked-output path")
    for header in ("# Object files:", "# Sections:", "# Symbols:"):
        if text.splitlines().count(header) != 1:
            errors.append(f"missing or duplicate section: {header}")
    section = ""
    objects: list[str] = []
    symbols: list[str] = []
    for line in text.splitlines():
        if line in ("# Object files:", "# Sections:", "# Symbols:", "# Dead Stripped Symbols:"):
            section = line
            continue
        if not line or line.startswith("#"):
            continue
        if section == "# Object files:":
            match = _OBJECT.fullmatch(line)
            if match:
                objects.append(match.group(2))
            else:
                errors.append("unparsed object row")
        elif section == "# Symbols:":
            match = _SYMBOL.fullmatch(line)
            if match:
                symbols.append(match.group(1))
            else:
                errors.append("unparsed symbol row")
    if not objects or not symbols:
        errors.append("map must contain objects and symbols")
    forbidden = sorted(
        {m.group(0).lower() for row in objects + symbols for m in _FORBIDDEN.finditer(row)}
    )
    return {
        "path": str(path),
        "sha256": sha256_file(path),
        "result": "fail" if errors or forbidden else "pass",
        "architecture": architectures[0] if len(architectures) == 1 else "unknown",
        "objects": len(objects),
        "symbols": len(symbols),
        "forbidden": forbidden,
        "errors": sorted(set(errors)),
    }


def check(maps: Path, bundle: Path, *, required: tuple[str, ...] = REQUIRED) -> dict[str, Any]:
    errors: list[str] = []
    paths = sorted(maps.rglob("*.map")) if maps.is_dir() else []
    names = [p.name for p in paths]
    if not paths:
        errors.append("no link maps collected")
    for name in required:
        if names.count(name) != 1:
            errors.append(f"required map must appear exactly once: {name}")
    reports = []
    for path in paths:
        try:
            reports.append(inspect(path))
        except (OSError, UnicodeError) as exc:
            errors.append(f"cannot read link map {path}: {exc}")
    forbidden_files: list[str] = []
    if not bundle.is_dir():
        errors.append("bundle inventory is missing")
    else:
        forbidden_files = sorted(
            str(p.relative_to(bundle))
            for p in bundle.rglob("*")
            if p.name.lower() in _FORBIDDEN_FILES
        )
    return {
        "result": "fail"
        if errors or forbidden_files or any(r["result"] != "pass" for r in reports)
        else "pass",
        "maps": reports,
        "forbidden_files": forbidden_files,
        "errors": errors,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--maps", type=Path, required=True)
    parser.add_argument("--bundle", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    report = check(args.maps, args.bundle)
    atomic_write_json(args.output, report)
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0 if report["result"] == "pass" else 1


if __name__ == "__main__":
    raise SystemExit(main())
