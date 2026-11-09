# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FIXTURES = ROOT / "tests/checklst"


def test_original_checklst_observers_and_recordings_are_frozen() -> None:
    record = json.loads((FIXTURES / "original.json").read_text())
    assert record["architecture"] == "arm64"
    assert record["widgetset"] == "Cocoa"
    assert record["repeat_processes"] == 2
    assert (
        hashlib.sha256((ROOT / record["recorded_runner_path"]).read_bytes()).hexdigest()
        == record["tests/checklst/run-macos.sh"]
    )
    assert (
        hashlib.sha256((FIXTURES / "record-original-diagnostics.txt").read_bytes()).hexdigest()
        == record["diagnostics_sha256"]
    )
    for name, digest in record["fixtures"].items():
        assert hashlib.sha256((FIXTURES / name).read_bytes()).hexdigest() == digest
    for name in ("vectors.pas", "bindings.pas"):
        assert (
            hashlib.sha256((FIXTURES / name).read_bytes()).hexdigest()
            == record["tests/checklst/" + name]
        )


def test_script_recording_distinguishes_compilation_from_unsupported_execution() -> None:
    rows = (FIXTURES / "before-script.txt").read_text().splitlines()
    cases = [row for row in rows if row.startswith("CASE ")]
    assert len(cases) == 100
    assert sum("compile=1 " in row for row in cases) == 64
    assert sum("compile=0 " in row for row in cases) == 36
    assert all("execute=0 exception=0" in row for row in cases)
    assert rows[-1] == "COMPLETE checklst cases=100"
    assert "unsupported" in (FIXTURES / "original.json").read_text()


def test_native_binding_recording_covers_both_handle_states_and_events() -> None:
    rows = (FIXTURES / "before-bindings.txt").read_text().splitlines()
    assert rows.count("MODE realized=0") == 1
    assert rows.count("MODE realized=1") == 1
    assert sum(row.startswith("REGISTER ") for row in rows) == 16
    assert rows.count("REGISTER Count reader=1 writer=0") == 2
    assert rows.count("EVENT click sender=box") == 2
    assert rows.count("EVENT item sender=box index=2") == 2
    assert rows[-1] == "COMPLETE native-bindings modes=2"


def test_checklst_replacement_has_explicit_independent_license() -> None:
    text = (ROOT / "skychart/upsi_checklst.pas").read_text()
    assert "SPDX-License-Identifier: GPL-3.0-or-later" in text
    assert "UnitParser" not in text
    assert (ROOT / "docs/provenance/checklst.md").is_file()


def test_native_vm_build_requires_exact_checklst_comparison() -> None:
    makefile = (ROOT / "skychart/Makefile.in").read_text()
    assert "all: checklst-check" in makefile
    assert "../tests/checklst/run-macos.sh" in makefile
    runner = (FIXTURES / "run-macos.sh").read_text()
    assert "cmp tests/checklst/before-script.txt build/checklst/original-1.txt" in runner
    assert "cmp tests/checklst/before-bindings.txt build/checklst/bindings-1.txt" in runner
    assert "LIMITATION: pinned Pascal Script" in runner
