"""Scripted command runner. Any command without a matching rule fails the test."""

from __future__ import annotations

from collections.abc import Callable, Mapping, Sequence
from dataclasses import dataclass, field
from pathlib import Path

from cartes.errors import CommandError
from cartes.runner import Result

Handler = Callable[[list[str]], tuple[int, str, str]]


@dataclass
class FakeRunner:
    rules: list[tuple[tuple[str, ...], Handler]] = field(default_factory=list)
    calls: list[list[str]] = field(default_factory=list)
    envs: list[Mapping[str, str] | None] = field(default_factory=list)
    stdins: list[Path | None] = field(default_factory=list)
    timeouts: list[float | None] = field(default_factory=list)

    def on(
        self, *prefix: str, rc: int = 0, out: str = "", err: str = "", fn: Handler | None = None
    ) -> FakeRunner:
        handler: Handler = fn or (lambda _a: (rc, out, err))
        self.rules.insert(0, (prefix, handler))  # later rules win
        return self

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
        self.calls.append(argv)
        self.envs.append(env)
        self.stdins.append(stdin_path)
        self.timeouts.append(timeout)
        for prefix, handler in self.rules:
            if tuple(argv[: len(prefix)]) == prefix or _contains(argv, prefix):
                rc, out, err = handler(argv)
                if check and rc != 0:
                    raise CommandError(argv, rc, err)
                return Result(argv, rc, out, err)
        raise AssertionError(f"unexpected command: {argv}")

    def called(self, *needle: str) -> list[list[str]]:
        return [c for c in self.calls if _contains(c, needle)]


def _contains(argv: list[str], needle: tuple[str, ...]) -> bool:
    n = len(needle)
    return any(tuple(argv[i : i + n]) == needle for i in range(len(argv) - n + 1))
