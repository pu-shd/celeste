# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Retry transient container dependency downloads without changing a hash/pin/gate."""

from __future__ import annotations

import argparse
import os
import platform
import re
import subprocess
import tempfile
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


NATIVE_DOWNLOAD = (
    "[shellcheck]\n"
    "url=https://github.com/koalaman/shellcheck/releases/download/v0.11.0/"
    "shellcheck-v0.11.0.linux.aarch64.tar.xz?download=1\n"
    "sha256=12b331c1d2db6b9eb13cfca64306b1b157a86eb69db83023e261eaa7e7c14588\n"
    "extract=tar\nextract_path=shellcheck-v0.11.0/shellcheck\n"
)


def install(
    python: Path,
    requirements: Path,
    run: Run,
    pause: Callable[[int], None],
    *,
    build_options: bool = False,
) -> int:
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
    download = NATIVE_DOWNLOAD
    for attempt in range(1, 5):
        command = argv
        if build_options:
            command = [
                *argv,
                "--config-settings=--build-option=setuptools_download",
                "--config-settings=--build-option=--download-scripts=" + download,
            ]
        result = run(command)
        print(result.stdout, end="")
        print(result.stderr, end="")
        if result.returncode == 0:
            print(f"PASS: hash-locked dependency installation (attempt {attempt}/4)")
            return 0
        output = (result.stdout + result.stderr).lower()
        expired_release_url = build_options and "http error 618: jwt:expired" in output
        if (
            "hash mismatch" in output
            or "do not match the hashes" in output
            or (not expired_release_url and not any(marker in output for marker in TRANSIENT))
            or attempt == 4
        ):
            print(f"FAILED: hash-locked dependency installation, status={result.returncode}")
            return result.returncode
        if expired_release_url:
            download = NATIVE_DOWNLOAD.replace(
                "?download=1\n", f"?download=1&retry={time.time_ns()}\n"
            )
        print(f"Retrying transient dependency download after attempt {attempt}/4")
        pause(2**attempt)
    raise AssertionError("dependency retry loop did not return a result")


def prepare_shellcheck(
    python: Path, requirements: Path, run: Run, pause: Callable[[int], None]
) -> int:
    """Use upstream's build options for the identical, hash-pinned native release."""
    lines = requirements.read_text().splitlines(keepends=True)
    head = "shellcheck-py==0.11.0.1"
    starts = [i for i, line in enumerate(lines) if line.strip() in {head, head + " " + chr(92)}]
    if len(starts) != 1:
        raise ValueError("exactly one pinned shellcheck requirement is required")
    start = starts[0]
    stop = start + 1
    while stop < len(lines) and lines[stop].startswith((" ", "\t")):
        stop += 1
    hashes = 0
    for line in lines[start + 1 : stop]:
        value = line.strip().removesuffix(chr(92)).strip()
        if value.startswith("#"):
            continue
        if not re.fullmatch(r"--hash=sha256:[0-9a-f]{64}", value):
            raise ValueError("unparsed pinned shellcheck hash inventory")
        hashes += 1
    if not hashes:
        raise ValueError("pinned shellcheck requirement lacks source hashes")
    with tempfile.TemporaryDirectory(prefix="celeste-shellcheck-") as directory:
        child = Path(directory) / "shellcheck.lock"
        child.write_text("".join(lines[start:stop]))
        return install(python, child, run, pause, build_options=True)


def container_allowed() -> bool:
    # BuildKit build steps do not expose the runtime /.dockerenv marker.
    return (
        os.environ.get("CELESTE_CONTAINER_BOOTSTRAP") == "1"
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
    if args.requirements.name == "requirements-dev.lock":
        try:
            status = prepare_shellcheck(args.python, args.requirements, _run, time.sleep)
        except ValueError as error:
            print(f"FAILED: dependency bootstrap: {error}")
            return 2
        if status:
            return status
    return install(args.python, args.requirements, _run, time.sleep)


if __name__ == "__main__":
    raise SystemExit(main())
