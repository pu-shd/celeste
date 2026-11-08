"""Gatekeeper assessment of the final distribution."""

from __future__ import annotations

from pathlib import Path

from cartes.boundary import Check
from cartes.runner import Runner


def spctl_args(kind: str) -> list[str]:
    """kind is 'execute' for applications or 'open' for disk images."""
    args = ["/usr/sbin/spctl", "--assess", "--type", kind, "-vv"]
    if kind == "open":
        args += ["--context", "context:primary-signature"]
    return args


def interpret(name: str, returncode: int, text: str) -> Check:
    """Pass only on an explicit acceptance as a notarized Developer ID item."""
    if returncode == 0 and ": accepted" in text and "source=Notarized Developer ID" in text:
        return Check(name, "pass", "accepted, Notarized Developer ID")
    return Check(name, "fail", text.strip()[-200:] or f"spctl exit {returncode}")


def assess(runner: Runner, path: Path, *, kind: str) -> Check:
    res = runner.run([*spctl_args(kind), str(path)], check=False)
    return interpret(f"gatekeeper:{path.name}", res.returncode, res.stdout + res.stderr)
