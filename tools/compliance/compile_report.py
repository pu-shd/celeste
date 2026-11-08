# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Require explicit ELF64/AArch64 evidence for every Linux compile-check program."""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any

PROGRAMS = ("cdc", "varobs", "catgen")


def check(directory: Path) -> dict[str, Any]:
    errors: list[str] = []
    programs: dict[str, Any] = {}
    for name in PROGRAMS:
        file = directory / f"{name}-elf.txt"
        try:
            text = file.read_text()
        except OSError:
            errors.append(f"missing compiled-program evidence: {name}")
            continue
        classes = re.findall(r"^\s*Class:\s*(.+)$", text, re.MULTILINE)
        machines = re.findall(r"^\s*Machine:\s*(.+)$", text, re.MULTILINE)
        if (
            text.splitlines().count("ELF Header:") != 1
            or classes != ["ELF64"]
            or machines != ["AArch64"]
        ):
            errors.append(f"missing, unparsed or non-AArch64 ELF output: {name}")
            continue
        programs[name] = {"class": classes[0], "machine": machines[0]}
    return {"result": "fail" if errors else "pass", "programs": programs, "errors": errors}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--directory", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    report = check(args.directory)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0 if report["result"] == "pass" else 1


if __name__ == "__main__":
    raise SystemExit(main())
