"""Detect new upstream SkyChart releases and propose an updated lock.

Proposals only change upstream.lock.json; they go through a reviewed PR and the usual CI
before any local release can use them.
"""

from __future__ import annotations

import copy
import re
import tempfile
from pathlib import Path
from typing import Any

from cartes.errors import CartesError
from cartes.fetch import GIT_ENV, fetch_git
from cartes.fsutil import sha256_file
from cartes.locks import GitSource, UpstreamLock
from cartes.runner import Runner

TAG_RE = re.compile(r"^refs/tags/(?P<major>[0-9]+)\.(?P<minor>[0-9]+)-(?P<rev>[0-9]+)$")


def latest_tag(runner: Runner, url: str) -> tuple[str, str]:
    """Return (tag ref, peeled commit) of the highest <major>.<minor>-<rev> tag."""
    out = runner.run(["git", "ls-remote", "--tags", "--", url], env=GIT_ENV).stdout
    peeled: dict[str, str] = {}
    plain: dict[str, str] = {}
    for line in out.splitlines():
        sha, _, ref = line.partition("\t")
        if ref.endswith("^{}"):
            peeled[ref[:-3]] = sha
        else:
            plain[ref] = sha
    candidates = []
    for ref in plain:
        m = TAG_RE.match(ref)
        if m:
            candidates.append(((int(m["major"]), int(m["minor"]), int(m["rev"])), ref))
    if not candidates:
        raise CartesError(f"no release tags found at {url}")
    _, ref = max(candidates)
    return ref, peeled.get(ref, plain[ref])


def propose(runner: Runner, lock: UpstreamLock, name: str = "skychart") -> dict[str, Any] | None:
    """Return an updated lock document, or None when the lock is current."""
    src = lock.source(name)
    if "based_on" in lock.raw:
        base = lock.raw["based_on"]
        ref, commit = latest_tag(runner, base["url"])
        if ref == base["ref"] and commit == base["commit"]:
            return None
        if ref == base["ref"]:
            raise CartesError(
                f"upstream tag {ref} was moved from {base['commit']} to {commit}; "
                "investigate before updating"
            )
        raise CartesError(
            f"upstream {ref} at {commit} requires a reviewed fork merge; "
            "the fork pin and based_on must be updated deliberately"
        )
    ref, commit = latest_tag(runner, src.url)
    if ref == src.ref and commit == src.commit:
        return None
    if ref == src.ref and commit != src.commit:
        raise CartesError(
            f"upstream tag {ref} was moved from {src.commit} to {commit}; "
            "investigate before updating"
        )
    new = copy.deepcopy(lock.raw)
    new["upstream_version"] = ref.removeprefix("refs/tags/")
    for s in new["sources"]:
        if s["name"] == name:
            s["ref"], s["commit"] = ref, commit
    with tempfile.TemporaryDirectory() as tmp:
        tree = Path(tmp) / name
        fetch_git(runner, GitSource(name, src.url, ref, commit, src.license_files), tree)
        for v in new["vendored_binaries"]:
            if v["source"] == name:
                path = tree / v["path"]
                if not path.is_file():
                    raise CartesError(f"vendored binary {v['path']} disappeared upstream")
                v["sha256"] = sha256_file(path)
        missing = [f for f in src.license_files if not (tree / f).is_file()]
        if missing:
            raise CartesError(f"license files disappeared upstream: {missing}")
    return new
