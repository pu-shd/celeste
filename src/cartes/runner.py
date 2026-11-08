"""The single place where external commands run.

Commands are always argument lists; nothing is ever passed through a shell. Tests replace
the runner with a fake that records calls and returns scripted results.
"""

from __future__ import annotations

import contextlib
import logging
import subprocess
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from pathlib import Path
from typing import IO, Protocol

from cartes.errors import CommandError

log = logging.getLogger(__name__)


@dataclass(frozen=True)
class Result:
    args: list[str]
    returncode: int
    stdout: str
    stderr: str


class Runner(Protocol):
    def run(
        self,
        args: Sequence[str],
        *,
        cwd: Path | None = None,
        env: Mapping[str, str] | None = None,
        check: bool = True,
        timeout: float | None = None,
        stdout_path: Path | None = None,
        stdin_path: Path | None = None,
    ) -> Result: ...


class SubprocessRunner:
    """Runs commands with subprocess. Output may be streamed to a log file.

    stdin is /dev/null unless stdin_path names a file to feed the command, so no command
    can read the operator's terminal and secrets never need to appear in argv.
    """

    def run(
        self,
        args: Sequence[str],
        *,
        cwd: Path | None = None,
        env: Mapping[str, str] | None = None,
        check: bool = True,
        timeout: float | None = None,
        stdout_path: Path | None = None,
        stdin_path: Path | None = None,
    ) -> Result:
        argv = [str(a) for a in args]
        log.debug("run: %s", argv)
        with contextlib.ExitStack() as stack:
            stdin = (
                stack.enter_context(stdin_path.open("rb"))
                if stdin_path is not None
                else subprocess.DEVNULL
            )
            return self._run(argv, cwd, env, check, timeout, stdout_path, stdin)

    def _run(
        self,
        argv: list[str],
        cwd: Path | None,
        env: Mapping[str, str] | None,
        check: bool,
        timeout: float | None,
        stdout_path: Path | None,
        stdin: IO[bytes] | int,
    ) -> Result:
        if stdout_path is not None:
            stdout_path.parent.mkdir(parents=True, exist_ok=True)
            with stdout_path.open("ab") as fh:
                proc = subprocess.run(
                    argv,
                    cwd=cwd,
                    env=dict(env) if env is not None else None,
                    stdin=stdin,
                    stdout=fh,
                    stderr=subprocess.STDOUT,
                    timeout=timeout,
                    check=False,
                )
            result = Result(argv, proc.returncode, "", "")
            if check and proc.returncode != 0:
                raise CommandError(argv, proc.returncode, f"see log {stdout_path}")
            return result
        proc2 = subprocess.run(
            argv,
            cwd=cwd,
            env=dict(env) if env is not None else None,
            stdin=stdin,
            capture_output=True,
            text=True,
            timeout=timeout,
            check=False,
        )
        result = Result(argv, proc2.returncode, proc2.stdout, proc2.stderr)
        if check and proc2.returncode != 0:
            raise CommandError(argv, proc2.returncode, proc2.stderr)
        return result
