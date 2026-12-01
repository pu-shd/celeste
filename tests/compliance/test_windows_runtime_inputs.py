# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import os
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]
APP_FILES = {
    "skychart/cdc.exe": "skychart.exe",
    "skychart/cdcicon.exe": "cdcicon.exe",
    "skychart/catgen.exe": "catgen.exe",
    "varobs/varobs.exe": "varobs.exe",
    "skychart/library/wcs/libcdcwcs.dll": "libcdcwcs.dll",
    "skychart/library/chealpix/libchealpix.dll": "libchealpix.dll",
    "skychart/library/calceph/libcalceph.dll": "libcalceph.dll",
}


@pytest.mark.parametrize(("target", "suffix"), [("win32", ""), ("win64", "-x64")])
def test_windows_installer_uses_explicit_source_built_runtimes(
    tmp_path: Path, target: str, suffix: str
) -> None:
    for name in APP_FILES:
        path = tmp_path / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(name)
    stub = tmp_path / "strip"
    stub.write_text('#!/bin/sh\n[ "$1" = -o ] || exit 2\ncp "$3" "$2"\n')
    stub.chmod(0o755)
    runtime = tmp_path / "runtime inputs"
    runtime.mkdir()
    destination = tmp_path / "installed app"
    command = ["bash", str(ROOT / "install_win.sh"), target, str(destination)]
    env = {
        **os.environ,
        "NAVCELESTE_WINDOWS_RUNTIME_DIR": str(runtime),
        "PATH": str(tmp_path) + os.pathsep + os.environ["PATH"],
    }
    result = subprocess.run(command, cwd=tmp_path, env=env, capture_output=True, text=True)
    assert result.returncode != 0
    assert "sqlite3.dll" in result.stderr
    assert not destination.exists()
    for name in ["sqlite3.dll", f"libssl-3{suffix}.dll", f"libcrypto-3{suffix}.dll", "xplanet.exe"]:
        (runtime / name).write_text(name)
    for _ in range(2):
        subprocess.run(command, cwd=tmp_path, env=env, check=True)
    for source, name in APP_FILES.items():
        assert (destination / name).read_text() == source
    assert (destination / "sqlite3.dll").read_text() == "sqlite3.dll"
    assert (destination / f"libssl-3{suffix}.dll").exists()
    assert (destination / f"libcrypto-3{suffix}.dll").exists()
    assert (destination / "data/planet/xplanet.exe").read_text() == "xplanet.exe"
