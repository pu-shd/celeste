# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Exercise the unchanged sorter launcher with deployment boundaries mocked."""

import runpy
import subprocess
from pathlib import Path
from typing import Any
from unittest.mock import patch

import pytest

ROOT = Path(__file__).resolve().parents[2]


def test_sort_launcher_consumes_the_current_isolated_build_environment(
    capsys: pytest.CaptureFixture[str],
) -> None:
    main = runpy.run_path(str(ROOT / "tests/sort/cleanroom/run_suite.py"))["main"]
    calls: list[list[str]] = []

    def run(args: list[str], **kwargs: Any) -> subprocess.CompletedProcess[str]:
        calls.append(args)
        output = ""
        if args[-1] == "-iV":
            output = "3.2.3"
        elif args[0].endswith("/compare_tests"):
            output = "PASS comparison suite: 9 checks\n"
        elif args[0].endswith("/external_sort_tests"):
            output = "PASS external sort suite: 10 checks\n"
        return subprocess.CompletedProcess(args, 0, output, "")

    with (
        patch.dict(
            "os.environ",
            {"NAVCELESTE_COMPILE_CONTAINER": "1", "NAVCELESTE_FPC": "/fixture/fpc"},
            clear=True,
        ),
        patch("platform.system", return_value="Linux"),
        patch("platform.machine", return_value="aarch64"),
        patch.object(Path, "is_file", return_value=True),
        patch("subprocess.run", side_effect=run),
    ):
        main()
    assert len(calls) == 7
    assert calls[0] == ["/fixture/fpc", "-iV"]
    assert all(args[0] == "/fixture/fpc" for args in calls[1:4])
    assert "PASS clean-room sorter suite completed" in capsys.readouterr().out


@pytest.mark.parametrize("machine,flag", [("aarch64", "0"), ("unrecognized", "1")])
def test_sort_launcher_keeps_the_container_and_architecture_boundaries(
    machine: str, flag: str
) -> None:
    main = runpy.run_path(str(ROOT / "tests/sort/cleanroom/run_suite.py"))["main"]
    with (
        patch.dict(
            "os.environ",
            {"NAVCELESTE_COMPILE_CONTAINER": flag, "NAVCELESTE_FPC": "/fixture/fpc"},
            clear=True,
        ),
        patch("platform.system", return_value="Linux"),
        patch("platform.machine", return_value=machine),
        patch.object(Path, "is_file", return_value=True),
        patch("subprocess.run") as run,
    ):
        with pytest.raises(RuntimeError, match="Isolated Linux AArch64"):
            main()
        run.assert_not_called()
