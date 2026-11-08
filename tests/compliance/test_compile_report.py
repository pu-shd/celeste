# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors

from pathlib import Path

import pytest

from tools.compliance.compile_report import check

HEADER = "ELF Header:\n  Class: ELF64\n  Machine: AArch64\n"


def write_reports(root: Path) -> None:
    for name in ("cdc", "varobs", "catgen"):
        (root / f"{name}-elf.txt").write_text(HEADER)


def test_all_three_programs_must_compile_for_arm64(tmp_path: Path) -> None:
    write_reports(tmp_path)
    report = check(tmp_path)
    assert report["result"] == "pass"
    assert sorted(report["programs"]) == ["catgen", "cdc", "varobs"]
    assert {p["machine"] for p in report["programs"].values()} == {"AArch64"}


@pytest.mark.parametrize(
    "change", ["missing", "empty", "machine", "class", "duplicate", "unparsed"]
)
def test_missing_or_wrong_compiler_output_fails(tmp_path: Path, change: str) -> None:
    write_reports(tmp_path)
    path = tmp_path / "varobs-elf.txt"
    if change == "missing":
        path.unlink()
    elif change == "empty":
        path.write_text("")
    elif change == "machine":
        path.write_text(HEADER.replace("AArch64", "unknown"))
    elif change == "class":
        path.write_text(HEADER.replace("ELF64", "ELF32"))
    elif change == "duplicate":
        path.write_text(HEADER + "  Machine: AArch64\n")
    else:
        path.write_text("compiler command skipped")
    report = check(tmp_path)
    assert report["result"] == "fail"
    assert report["errors"]
