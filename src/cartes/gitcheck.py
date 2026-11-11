"""Packaging checkout and CI gates."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from cartes.errors import IntegrityError
from cartes.runner import Runner


def _git(runner: Runner, repo_root: Path, *args: str) -> str:
    return runner.run(["git", *args], cwd=repo_root).stdout


def clean_head(runner: Runner, repo_root: Path, main_ref: str = "origin/packaging") -> str:
    status = _git(runner, repo_root, "status", "--porcelain", "--untracked-files=all")
    if status.strip():
        raise IntegrityError(f"packaging checkout is not clean:\n{status}")
    head = _git(runner, repo_root, "rev-parse", "HEAD").strip()
    _git(runner, repo_root, "fetch", "--quiet", "origin")
    res = runner.run(
        ["git", "merge-base", "--is-ancestor", head, main_ref], cwd=repo_root, check=False
    )
    if res.returncode != 0:
        raise IntegrityError(
            f"packaging commit {head} is not on {main_ref}; release only reviewed, merged commits"
        )
    return head


def required_checks_passed(
    runner: Runner, repo: str, commit: str, required: tuple[str, ...]
) -> list[dict[str, str]]:
    out = runner.run(
        [
            "gh",
            "api",
            "--paginate",
            "--slurp",
            f"repos/{repo}/commits/{commit}/check-runs?per_page=100",
        ]
    ).stdout
    pages: list[dict[str, Any]] = json.loads(out)
    runs = [r for page in pages for r in page.get("check_runs", [])]
    latest: dict[str, dict[str, Any]] = {}
    for run in runs:
        name = run["name"]
        if name not in latest or run.get("started_at", "") > latest[name].get("started_at", ""):
            latest[name] = run
    results, problems = [], []
    for name in required:
        run = latest.get(name)
        if run is None:
            problems.append(f"{name}: no check run")
        elif run.get("status") != "completed" or run.get("conclusion") != "success":
            problems.append(f"{name}: {run.get('status')}/{run.get('conclusion')}")
        else:
            results.append(
                {"name": name, "conclusion": "success", "url": str(run.get("html_url", ""))}
            )
    if problems or not results:
        raise IntegrityError(
            f"required CI checks have not passed for {commit}: "
            + ("; ".join(problems) or "none configured")
        )
    return results


def packaging_snapshot(runner: Runner, repo_root: Path, commit: str, dest: Path) -> Path:
    runner.run(
        [
            "git",
            "archive",
            "--format=tar.gz",
            f"--prefix=cartes-{commit[:12]}/",
            f"--output={dest}",
            commit,
        ],
        cwd=repo_root,
    )
    return dest
