"""Where build commands execute.

An executor turns an argument list into the argument list that runs it in the build
environment: the operator account (toolchain detection only), the unprivileged build
account (`sudo -u`), or a disposable macOS virtual machine (`ssh`, see cartes.vm). Every
executor starts the command with an explicit, minimal environment, so nothing from the
operator's environment (tokens, agent sockets) reaches upstream code.

The helpers below inspect files through the executor rather than the local filesystem,
because the build environment may be a different machine.
"""

from __future__ import annotations

import re
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from pathlib import Path
from typing import Protocol

from cartes.boundary import as_build_user
from cartes.errors import IntegrityError
from cartes.runner import Runner

SHA256_RE = re.compile(r"^([0-9a-f]{64})\s")


class Executor(Protocol):
    @property
    def label(self) -> str: ...

    def command(self, argv: Sequence[str], env: Mapping[str, str] | None = None) -> list[str]: ...


def env_args(env: Mapping[str, str]) -> list[str]:
    return [f"{k}={v}" for k, v in sorted(env.items())]


@dataclass(frozen=True)
class LocalExecutor:
    """The operator account with a cleared environment. Never runs fetched code."""

    home: Path

    @property
    def label(self) -> str:
        return "local"

    def command(self, argv: Sequence[str], env: Mapping[str, str] | None = None) -> list[str]:
        base = {"HOME": str(self.home), "LANG": "C", "LC_ALL": "C"}
        return ["/usr/bin/env", "-i", *env_args({**base, **(env or {})}), *argv]


@dataclass(frozen=True)
class BuildUserExecutor:
    user: str
    home: Path

    @property
    def label(self) -> str:
        return f"user:{self.user}"

    def command(self, argv: Sequence[str], env: Mapping[str, str] | None = None) -> list[str]:
        return as_build_user(self.user, self.home, argv, dict(env or {}))


def is_dir(runner: Runner, ex: Executor, path: Path) -> bool:
    return runner.run(ex.command(["/bin/test", "-d", str(path)]), check=False).returncode == 0


def read_text(runner: Runner, ex: Executor, path: Path) -> str | None:
    res = runner.run(ex.command(["/bin/cat", str(path)]), check=False)
    return res.stdout if res.returncode == 0 else None


def realpath(runner: Runner, ex: Executor, path: Path) -> Path:
    out = runner.run(ex.command(["/bin/realpath", str(path)])).stdout.strip()
    if not out.startswith("/"):
        raise IntegrityError(f"cannot resolve {path}: {out!r}")
    return Path(out)


def sha256(runner: Runner, ex: Executor, path: Path) -> str:
    out = runner.run(ex.command(["/usr/bin/shasum", "-a", "256", str(path)])).stdout
    match = SHA256_RE.match(out)
    if not match:
        raise IntegrityError(f"cannot parse shasum output for {path}: {out[:80]!r}")
    return match.group(1)
