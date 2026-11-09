# SPDX-FileCopyrightText: 2026 catoastro contributors
# SPDX-License-Identifier: GPL-3.0-or-later
"""Compile only newly authored units/tests, inside an isolated VM or container."""

import os
import platform
import subprocess
import sys
import tempfile
from pathlib import Path


def main() -> None:
    if (
        platform.system() != "Linux"
        or platform.machine() != "aarch64"
        or not Path("/.dockerenv").is_file()
        or os.environ.get("NAVCELESTE_COMPILE_CONTAINER") != "1"
    ):
        raise RuntimeError("Isolated Linux AArch64 compiler container required")
    compiler = os.environ["NAVCELESTE_FPC"]
    version = subprocess.run(
        [compiler, "-iV"], check=True, capture_output=True, text=True, timeout=30
    ).stdout.strip()
    if version != "3.2.3":
        raise RuntimeError("Pinned FPC 3.2.3 required")
    root = Path(__file__).resolve().parents[3]
    tests = root / "tests/sort/cleanroom"
    units = root / "skychart/component/recordsort"
    with tempfile.TemporaryDirectory(prefix="cdc-sort-tests-") as scratch:
        build = Path(scratch)
        for name in ("sort_driver", "compare_tests", "external_sort_tests"):
            subprocess.run(
                [
                    compiler,
                    "-B",
                    "-Mobjfpc",
                    "-Sh",
                    "-Cr",
                    "-Co",
                    "-Ci",
                    "-Sa",
                    "-gl",
                    "-Fu" + str(units),
                    "-FU" + str(build),
                    "-FE" + str(build),
                    str(tests / (name + ".pas")),
                ],
                cwd=build,
                check=True,
                timeout=120,
            )
        result = subprocess.run(
            [str(build / "compare_tests")], check=True, capture_output=True, text=True, timeout=120
        )
        print(result.stdout, end="", flush=True)
        if "PASS comparison suite: 9 checks" not in result.stdout:
            raise RuntimeError("Missing comparison-suite completion evidence")
        result = subprocess.run(
            [str(build / "external_sort_tests"), str(build)],
            check=True,
            capture_output=True,
            text=True,
            timeout=120,
        )
        print(result.stdout, end="", flush=True)
        if "PASS external sort suite: 10 checks" not in result.stdout:
            raise RuntimeError("Missing external-sort-suite completion evidence")
        environment = dict(os.environ, SORT_DRIVER=str(build / "sort_driver"))
        subprocess.run(
            [sys.executable, str(tests / "test_sort.py")], env=environment, check=True, timeout=600
        )
        print("PASS clean-room sorter suite completed", flush=True)


if __name__ == "__main__":
    main()
