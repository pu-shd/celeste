"""Metadata-only upstream tracking. No checkout, upstream execution, PR or merge."""

from __future__ import annotations

import html
import json
import re
import tempfile
from pathlib import Path
from typing import Any

from cartes.errors import CartesError
from cartes.fetch import GIT_ENV
from cartes.runner import Runner
from cartes.upstream import TAG_RE

UPSTREAM = "https://github.com/pchev/skychart.git"
SHA = re.compile(r"[0-9a-f]{40}")
CATEGORIES = {"replaced", "data", "security", "rebrand"}
# Cartes was retired into this repository; notices may only be filed here.
NOTICE_REPO = "pu-shd/celeste"


def load_rules(root: Path) -> dict[str, Any]:
    doc = json.loads((root / "config/upstream-tracking.json").read_text())
    if (
        not isinstance(doc, dict)
        or set(doc) != {"schema_version", "rules"}
        or doc["schema_version"] != 1
        or not isinstance(doc["rules"], dict)
        or set(doc["rules"]) != CATEGORIES
    ):
        raise CartesError("invalid upstream tracking rules")
    for patterns in doc["rules"].values():
        if not isinstance(patterns, list) or not patterns:
            raise CartesError("empty upstream tracking rules")
        for pattern in patterns:
            if not isinstance(pattern, str) or not pattern:
                raise CartesError("invalid upstream tracking pattern")
            re.compile(pattern)
    return doc


def version(ref: str) -> tuple[int, ...]:
    match = TAG_RE.fullmatch(ref)
    if match is None:
        raise CartesError("invalid upstream release tag")
    return tuple(int(match[key]) for key in ("major", "minor", "rev"))


def new_tags(runner: Runner, base: dict[str, Any]) -> list[tuple[str, str]]:
    """Read every release tag, verify the current base, and return all newer tags."""
    tags: dict[str, str] = {}
    peeled: dict[str, str] = {}
    output = runner.run(["git", "ls-remote", "--tags", "--", UPSTREAM], env=GIT_ENV).stdout
    for line in output.splitlines():
        commit, tab, ref = line.partition("\t")
        if not tab or not SHA.fullmatch(commit):
            raise CartesError("unparsed upstream tag response")
        target = peeled if ref.endswith("^{}") else tags
        key = ref.removesuffix("^{}")
        if key in target:
            raise CartesError("duplicate upstream ref")
        target[key] = commit
    tags.update(peeled)
    if tags.get(base["ref"]) != base["commit"]:
        raise CartesError("upstream base tag missing or moved")
    current = version(base["ref"])
    return [
        (ref.removeprefix("refs/tags/"), tags[ref])
        for ref in sorted((ref for ref in tags if TAG_RE.fullmatch(ref)), key=version)
        if version(ref) > current
    ]


def read_delta(runner: Runner, base: dict[str, Any], tag: str, commit: str) -> dict[str, Any]:
    """Fetch into an empty bare repo and read only log/numstat; never materialize code."""
    version("refs/tags/" + tag)
    if base.get("url") != UPSTREAM or not all(
        SHA.fullmatch(value) for value in (commit, base["commit"])
    ):
        raise CartesError("invalid upstream delta identity")
    with tempfile.TemporaryDirectory() as directory:
        tree = Path(directory)

        def git(*args: str) -> str:
            return runner.run(["git", *args], cwd=tree, env=GIT_ENV).stdout

        git("init", "--bare", "--template=")
        git(
            "fetch",
            "--no-tags",
            "--",
            UPSTREAM,
            base["ref"] + ":refs/tags/base",
            "refs/tags/" + tag + ":refs/tags/incoming",
        )
        for ref, expected in ((base["ref"], base["commit"]), ("refs/tags/" + tag, commit)):
            local = "base" if ref == base["ref"] else "incoming"
            resolved = git("rev-parse", "--verify", "refs/tags/" + local + "^{commit}").strip()
            if resolved != expected:
                raise CartesError("upstream fetched object mismatch: " + ref)
        git("merge-base", "--is-ancestor", base["commit"], commit)
        raw_log = git("log", "--format=%H%x00%B", "-z", base["commit"] + ".." + commit)
        raw_stat = git("diff", "--numstat", "-z", "--no-renames", base["commit"], commit)
    parts = raw_log.split("\0")
    if parts[-1] != "" or len(parts) % 2 != 1:
        raise CartesError("unparsed upstream changelog")
    commits = []
    for index in range(0, len(parts) - 1, 2):
        if not SHA.fullmatch(parts[index]):
            raise CartesError("invalid changelog commit")
        commits.append({"commit": parts[index], "message": parts[index + 1].strip()})
    files = []
    if raw_stat and not raw_stat.endswith("\0"):
        raise CartesError("unparsed upstream diffstat")
    for record in raw_stat.split("\0")[:-1]:
        fields = record.split("\t", 2)
        if (
            len(fields) != 3
            or not fields[2]
            or not all(value == "-" or value.isdecimal() for value in fields[:2])
        ):
            raise CartesError("invalid upstream diffstat")
        files.append({"path": fields[2], "added": fields[0], "removed": fields[1]})
    if not commits and commit != base["commit"]:
        raise CartesError("new upstream tag has no commits after base")
    return {
        "from": base["ref"].removeprefix("refs/tags/"),
        "to": tag,
        "base_commit": base["commit"],
        "commit": commit,
        "commits": commits,
        "files": files,
    }


def flags(files: list[dict[str, Any]], rules: dict[str, Any]) -> dict[str, list[str]]:
    return {
        category: sorted(
            {
                file["path"]
                for file in files
                if any(re.search(pattern, file["path"], re.IGNORECASE) for pattern in patterns)
            }
        )
        for category, patterns in rules["rules"].items()
    }


def escaped(value: str) -> str:
    # Every non-alphanumeric punctuation mark becomes an entity in a pre element.
    # This also neutralizes mentions, Markdown links/images and malicious closing tags.
    return "".join(
        html.escape(char, quote=True)
        if char in "<>&\"'"
        else char
        if char.isalnum() or char in " /._-\n"
        else f"&#{ord(char)};"
        for char in value
    )


def block(value: str) -> str:
    return "<pre>" + escaped(value) + "</pre>\n"


def issue_body(delta: dict[str, Any], rules: dict[str, Any]) -> str:
    found = flags(delta["files"], rules)
    changelog = "\n\n".join(c["commit"] + " " + c["message"] for c in delta["commits"])
    diffstat = "\n".join(f"{f['added']} / {f['removed']} / {f['path']}" for f in delta["files"])
    body: str = (
        f"<!-- fork-upstream:{delta['to']}:{delta['commit']} -->\n"
        "Upstream tag and current-base commit range:\n\n"
        + block(f"{delta['from']} → {delta['to']}\n{delta['base_commit']}..{delta['commit']}")
        + "\n[Upstream comparison](https://github.com/pchev/skychart/compare/"
        + delta["base_commit"]
        + "..."
        + delta["commit"]
        + ")\n\n"
        + "## Changelog\n\n"
        + block(changelog or "No commits after current base.")
        + "\n## Diffstat (added / removed / path; - means binary)\n\n"
        + block(diffstat or "No changed files.")
        + "\n## Relevance flags\n\n"
    )
    for category, paths in found.items():
        body += f"{category}:\n\n" + block("\n".join(paths) if paths else "none") + "\n"
    body += (
        "## Suggested triage\n\n"
        "- Bug or security fix: merge promptly after review and all gates.\n"
        "- Feature: assess relevance to macOS / Apple Silicon and record the decision.\n"
        "- Replaced code or shipped data: owner approval required.\n"
        "- Rebrand paths: likely merge conflicts; retain the central identity and overlays.\n\n"
        + (
            "Owner approval required: replaced code or shipped data changed.\n\n"
            if found["replaced"] or found["data"]
            else ""
        )
        + "Follow [the merge procedure](../blob/packaging/docs/upstream-merge.md). "
        "Review the full tagged delta in a separate review clone. "
        "After licensing and provenance review, adapt approved changes on a Celeste branch. "
        "Run the history check and all fork gates, then update the packaging pin and "
        "run the full VM build and automated native tests. "
        "Clean-room replacements must use a new spec and separate review/implementation "
        "processes; never port by reading upstream replacement code.\n\n"
        "This notice changes no pin and starts no PR, merge or release. "
        "The detector reads metadata only and executes nothing fetched.\n"
    )
    if len(body.encode()) > 60000:
        raise CartesError("upstream issue body too large; manual review required")
    return body


def upsert(
    runner: Runner, repo: str, delta: dict[str, Any], rules: dict[str, Any]
) -> dict[str, Any]:
    if repo != NOTICE_REPO:
        raise CartesError(f"upstream notices are restricted to {NOTICE_REPO}")
    version("refs/tags/" + delta["to"])
    if not SHA.fullmatch(delta["commit"]) or not SHA.fullmatch(delta["base_commit"]):
        raise CartesError("invalid upstream issue commit")
    body = issue_body(delta, rules)
    pages = json.loads(
        runner.run(
            [
                "gh",
                "api",
                "--paginate",
                "--slurp",
                f"repos/{repo}/issues?state=all&per_page=100",
            ]
        ).stdout
    )
    if not isinstance(pages, list) or not pages or any(not isinstance(p, list) for p in pages):
        raise CartesError("unparsed upstream issue list")
    matches = []
    for page in pages:
        for item in page:
            if not isinstance(item, dict) or type(item.get("number")) is not int:
                raise CartesError("invalid upstream issue record")
            if "pull_request" in item:
                continue
            if f"<!-- fork-upstream:{delta['to']}:" in (item.get("body") or ""):
                matches.append(item)
    if len(matches) > 1:
        raise CartesError("duplicate upstream notices require owner reconciliation")
    url_pattern = r"https://github\.com/" + re.escape(NOTICE_REPO) + r"/issues/[0-9]+"
    existing = matches[0] if matches else None
    if existing:
        reported = re.search(
            r"<!-- fork-upstream:" + re.escape(delta["to"]) + r":([0-9a-f]{40}) -->",
            existing.get("body") or "",
        )
        if reported and reported[1] != delta["commit"]:
            raise CartesError("reported upstream tag moved; preserve evidence and investigate")
    if existing and not re.fullmatch(url_pattern, existing.get("html_url", "")):
        raise CartesError("invalid existing upstream issue URL")
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "notice.md"
        path.write_text(body)
        args = (
            ["gh", "issue", "edit", str(existing["number"])]
            if existing
            else [
                "gh",
                "issue",
                "create",
            ]
        )
        output = runner.run(
            [
                *args,
                "--repo",
                repo,
                "--title",
                f"Upstream {delta['to']}: integration review",
                "--body-file",
                str(path),
            ]
        ).stdout.strip()
    url = existing["html_url"] if existing else output
    if not re.fullmatch(url_pattern, url):
        raise CartesError("upstream issue creation did not return a valid issue URL")
    return {"created": existing is None, "updated": existing is not None, "url": url}


def detect(runner: Runner, root: Path, base: dict[str, Any], repo: str) -> dict[str, Any]:
    rules = load_rules(root)
    notices = []
    for tag, commit in new_tags(runner, base):
        delta = read_delta(runner, base, tag, commit)
        notices.append(
            {
                **delta,
                "flags": flags(delta["files"], rules),
                "issue": upsert(runner, repo, delta, rules),
            }
        )
    return {"update": bool(notices), "base": base, "notices": notices}
