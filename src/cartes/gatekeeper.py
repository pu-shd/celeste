"""Gatekeeper assessment of the final distribution."""

from __future__ import annotations

from pathlib import Path

from cartes.boundary import Check
from cartes.runner import Runner


def assess(runner: Runner, path: Path, *, kind: str) -> Check:
    """kind is 'execute' for applications or 'open' for disk images."""
    args = ["/usr/sbin/spctl", "--assess", "--type", kind, "-vv"]
    if kind == "open":
        args += ["--context", "context:primary-signature"]
    res = runner.run([*args, str(path)], check=False)
    text = res.stdout + res.stderr
    name = f"gatekeeper:{path.name}"
    if res.returncode == 0 and ": accepted" in text and "source=Notarized Developer ID" in text:
        return Check(name, "pass", "accepted, Notarized Developer ID")
    return Check(name, "fail", text.strip()[-200:] or f"spctl exit {res.returncode}")
