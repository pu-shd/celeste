"""Detect new upstream SkyChart releases and propose an updated lock.

Proposals only change upstream.lock.json; they go through a reviewed PR and the usual CI
before any local release can use them.
"""

from __future__ import annotations

import copy
import json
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


def fork_proposal(runner: Runner, lock: UpstreamLock) -> dict[str, Any] | None:
    """Describe an upstream change for human fork review without modifying the lock."""
    base = lock.raw.get("based_on")
    if not isinstance(base, dict):
        raise CartesError("fork update requires a based_on record")
    ref, commit = latest_tag(runner, base["url"])
    if not re.fullmatch(r"[0-9a-f]{40}", commit):
        raise CartesError("invalid upstream commit in tag response")
    if ref == base["ref"]:
        if commit != base["commit"]:
            raise CartesError(f"upstream tag {ref} was moved; investigate before merging")
        return None
    old_tag, new_tag = TAG_RE.fullmatch(base["ref"]), TAG_RE.fullmatch(ref)
    if old_tag is None or new_tag is None:
        raise CartesError("invalid release tag in fork update")
    old_version = tuple(int(old_tag[key]) for key in ("major", "minor", "rev"))
    new_version = tuple(int(new_tag[key]) for key in ("major", "minor", "rev"))
    if new_version < old_version:
        raise CartesError("upstream release tags regressed; investigate before merging")
    source = lock.source("skychart")
    return {
        "schema_version": 1,
        "kind": "fork-merge",
        "from": base["ref"].removeprefix("refs/tags/"),
        "to": ref.removeprefix("refs/tags/"),
        "upstream": {"url": base["url"], "ref": ref, "commit": commit},
        "fork": {"url": source.url, "ref": source.ref, "commit": source.commit},
    }


def open_fork_notice(runner: Runner, repo: str, proposal: dict[str, Any]) -> dict[str, Any]:
    """Create at most one issue for an exact upstream tag/commit; never push a lock."""
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo):
        raise CartesError("valid CARTES_GITHUB_REPO is required for an upstream issue")
    version = proposal["to"]
    commit = proposal["upstream"]["commit"]
    if (
        proposal.get("kind") != "fork-merge"
        or not re.fullmatch(r"[0-9]+\.[0-9]+-[0-9]+", version)
        or not re.fullmatch(r"[0-9a-f]{40}", commit)
    ):
        raise CartesError("invalid fork merge proposal")
    marker = f"fork-upstream:{version}:{commit}"
    existing = json.loads(
        runner.run(
            [
                "gh",
                "issue",
                "list",
                "--repo",
                repo,
                "--state",
                "all",
                "--search",
                '"' + marker + '" in:body',
                "--json",
                "number,url",
                "--limit",
                "100",
            ]
        ).stdout
    )
    url_pattern = r"https://github\.com/" + re.escape(repo) + r"/issues/[0-9]+"
    if not isinstance(existing, list):
        raise CartesError("unparsed upstream issue search")
    if existing:
        url = existing[0].get("url", "")
        if not re.fullmatch(url_pattern, url):
            raise CartesError("invalid existing upstream issue URL")
        return {"created": False, "url": url}
    body = (
        f"<!-- {marker} -->\n"
        f"Upstream **{version}** is available at `{commit}`.\n\n"
        f"Original repository: {proposal['upstream']['url']}\n"
        f"Current fork: {proposal['fork']['url']} at `{proposal['fork']['commit']}`.\n\n"
        "Review the tagged delta in a separate review clone and adapt approved changes on a "
        "Celeste branch before changing the packaging pin. "
        "Check removed components, frozen clean-room evidence, license/data inventories, "
        "link maps, full VM build and automated native tests. Do not replace the fork pin "
        "with an upstream commit. No release is started by this notice.\n"
    )
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "notice.md"
        path.write_text(body)
        url = runner.run(
            [
                "gh",
                "issue",
                "create",
                "--repo",
                repo,
                "--title",
                f"Upstream {version}: integration review",
                "--body-file",
                str(path),
            ]
        ).stdout.strip()
    if not re.fullmatch(url_pattern, url):
        raise CartesError("upstream issue creation did not return a valid issue URL")
    return {"created": True, "url": url}
