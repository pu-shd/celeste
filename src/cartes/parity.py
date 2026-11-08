"""Compare independent builds for source-import evidence, without changing release gates.

Mach-O bytes can differ because the program embeds its compilation timestamp. All
other files remain byte-exact, and every Mach-O must retain its arm64 architecture
and full dependency/version list. This check never substitutes for a release gate.
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any

from cartes import inventory
from cartes.errors import CartesError, IntegrityError
from cartes.fsutil import atomic_write_json
from cartes.runner import Runner, SubprocessRunner

_LIBRARY = re.compile(
    r"^(.+) \(compatibility version [0-9.]+, current version [0-9.]+(?:, weak)?\)$"
)


def _libraries(runner: Runner, path: Path) -> list[str]:
    lines = runner.run(["/usr/bin/otool", "-L", str(path)]).stdout.splitlines()
    if not lines or lines[0] != f"{path}:":
        raise IntegrityError("missing or unparsed otool header")
    libraries = [line.strip() for line in lines[1:]]
    if not libraries or any(not _LIBRARY.fullmatch(line) for line in libraries):
        raise IntegrityError("missing or unparsed otool dependencies")
    if len(set(libraries)) != len(libraries):
        raise IntegrityError("duplicate otool dependencies")
    return sorted(libraries)


def compare(runner: Runner, baseline: Path, candidate: Path) -> dict[str, Any]:
    expected = {e.path: e for e in inventory.scan(baseline)}
    actual = {e.path: e for e in inventory.scan(candidate)}
    differences = [f"missing: {p}" for p in sorted(expected.keys() - actual.keys())]
    differences += [f"unexpected: {p}" for p in sorted(actual.keys() - expected.keys())]
    if not expected or not any(e.macho for e in expected.values()):
        differences.append("baseline contains no Mach-O files")
    changed_hashes: list[str] = []
    macho: dict[str, Any] = {}
    for path in sorted(expected.keys() & actual.keys()):
        before, after = expected[path], actual[path]
        if (before.kind, before.mode, before.target, before.macho) != (
            after.kind,
            after.mode,
            after.target,
            after.macho,
        ):
            differences.append(f"kind/mode/target/Mach-O classification changed: {path}")
            continue
        if not before.macho:
            if before.sha256 != after.sha256 or before.size != after.size:
                differences.append(f"non-Mach-O contents changed: {path}")
            continue
        try:
            old_archs = inventory.archs(runner, baseline / path)
            new_archs = inventory.archs(runner, candidate / path)
            if old_archs != ["arm64"] or new_archs != ["arm64"]:
                differences.append(f"architecture must be arm64 in both builds: {path}")
            old_libs = _libraries(runner, baseline / path)
            new_libs = _libraries(runner, candidate / path)
            if old_libs != new_libs:
                differences.append(f"linked libraries changed: {path}")
            macho[path] = {
                "architecture": new_archs,
                "baseline_architecture": old_archs,
                "libraries": new_libs,
                "baseline_libraries": old_libs,
                "baseline_sha256": before.sha256,
                "candidate_sha256": after.sha256,
            }
            if before.sha256 != after.sha256:
                changed_hashes.append(path)
        except CartesError as exc:
            differences.append(f"Mach-O inspection failed: {path}: {exc}")
    return {
        "result": "fail" if differences else "pass",
        "rule": "exact paths/kinds/modes/targets/non-Mach-O hashes; arm64 + exact libraries",
        "baseline_entries": len(expected),
        "candidate_entries": len(actual),
        "non_macho_files": sum(e.kind == "file" and not e.macho for e in expected.values()),
        "macho": macho,
        "expected_macho_hash_differences": changed_hashes,
        "differences": differences,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True)
    parser.add_argument("--candidate", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    report = compare(SubprocessRunner(), args.baseline, args.candidate)
    atomic_write_json(args.output, report)
    print(json.dumps(report, indent=2, sort_keys=True))
    return 0 if report["result"] == "pass" else 1


if __name__ == "__main__":
    raise SystemExit(main())
