# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Retry transient container dependency downloads without changing a hash/pin/gate."""

from __future__ import annotations

import argparse
import os
import platform
import subprocess
import time
from collections.abc import Callable
from pathlib import Path

Run = Callable[[list[str]], subprocess.CompletedProcess[str]]
TRANSIENT = (
    "http error 504",
    "gateway time-out",
    "503 service unavailable",
    "502 bad gateway",
    "read timed out",
    "connection reset by peer",
    "temporary failure in name resolution",
)


def install(python: Path, requirements: Path, run: Run, pause: Callable[[int], None]) -> int:
    argv = [
        str(python),
        "-m",
        "pip",
        "install",
        "--require-hashes",
        "--no-deps",
        "-r",
        str(requirements),
    ]
    for attempt in range(1, 5):
        result = run(argv)
        print(result.stdout, end="")
        print(result.stderr, end="")
        if result.returncode == 0:
            print(f"PASS: hash-locked dependency installation (attempt {attempt}/4)")
            return 0
        output = (result.stdout + result.stderr).lower()
        if (
            "hash mismatch" in output
            or "do not match the hashes" in output
            or not any(marker in output for marker in TRANSIENT)
            or attempt == 4
        ):
            print(f"FAILED: hash-locked dependency installation, status={result.returncode}")
            return result.returncode
        print(f"Retrying transient dependency download after attempt {attempt}/4")
        pause(2**attempt)
    raise AssertionError("dependency retry loop did not return a result")


def container_allowed() -> bool:
    # BuildKit build steps do not expose the runtime /.dockerenv marker.
    return (
        os.environ.get("CATOASTRO_CONTAINER_BOOTSTRAP") == "1"
        and platform.system() == "Linux"
        and platform.machine() == "aarch64"
    )


def _run(argv: list[str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(argv, capture_output=True, text=True, check=False, timeout=900)


def main(argv: list[str] | None = None) -> int:
    if not container_allowed():
        print("FAILED: dependency bootstrap requires the isolated Linux AArch64 container")
        return 2
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--python", type=Path, required=True)
    parser.add_argument("--requirements", type=Path, required=True)
    args = parser.parse_args(argv)
    if (
        not args.python.is_file()
        or args.python.parent.name != "bin"
        or args.python.parent.parent.name != ".venv"
        or not args.requirements.is_file()
        or args.requirements.name not in {"requirements-dev.lock", "requirements-scan.lock"}
    ):
        print("FAILED: project virtual environment and frozen requirements are required")
        return 2
    return install(args.python, args.requirements, _run, time.sleep)


if __name__ == "__main__":
    raise SystemExit(main())
