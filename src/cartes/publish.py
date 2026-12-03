"""Publish verified bytes to a GitHub release without rebuilding or replacing anything.

Existing assets with the same name must be byte-identical (checked by downloading them);
otherwise publication stops. After upload every asset is downloaded again and compared to
the verified hash before the release leaves draft state.
"""

from __future__ import annotations

import json
import tempfile
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from cartes import config
from cartes.errors import CommandError, ConflictError, IntegrityError
from cartes.fsutil import sha256_file
from cartes.runner import Runner

GH_ENV_KEEP = ("HOME", "PATH", "GH_TOKEN", "GITHUB_TOKEN", "GH_CONFIG_DIR")


@dataclass(frozen=True)
class Asset:
    path: Path
    sha256: str

    @property
    def name(self) -> str:
        return self.path.name


def _gh(runner: Runner, args: list[str], check: bool = True) -> str:
    return runner.run(["gh", *args], check=check).stdout


def release_info(runner: Runner, repo: str, tag: str) -> dict[str, Any] | None:
    try:
        out = _gh(
            runner,
            [
                "release",
                "view",
                tag,
                "--repo",
                repo,
                "--json",
                "tagName,isDraft,isPrerelease,url,assets",
            ],
        )
    except CommandError as exc:
        if "release not found" in exc.stderr.lower() or "not found" in exc.stderr.lower():
            return None
        raise
    info: dict[str, Any] = json.loads(out)
    return info


def remote_tag_commit(runner: Runner, repo: str, tag: str) -> str | None:
    out = runner.run(
        [
            "git",
            "ls-remote",
            f"https://github.com/{repo}.git",
            f"refs/tags/{tag}",
            f"refs/tags/{tag}^{{}}",
        ],
        check=False,
    ).stdout
    refs: dict[str, str] = {}
    for line in out.splitlines():
        sha, _, name = line.partition("\t")
        if name:
            refs[name.strip()] = sha.strip()
    return refs.get(f"refs/tags/{tag}^{{}}") or refs.get(f"refs/tags/{tag}")


def _download(runner: Runner, repo: str, tag: str, name: str, dest_dir: Path) -> Path:
    _gh(
        runner,
        [
            "release",
            "download",
            tag,
            "--repo",
            repo,
            "--pattern",
            name,
            "--dir",
            str(dest_dir),
            "--clobber",
        ],
    )
    path = dest_dir / name
    if not path.is_file():
        raise IntegrityError(f"download of {name} produced no file")
    return path


def plan(runner: Runner, repo: str, tag: str, commit: str, assets: list[Asset]) -> dict[str, Any]:
    """Decide what publication would do; raise on any conflict. Makes no changes."""
    tag_commit = remote_tag_commit(runner, repo, tag)
    if tag_commit is not None and tag_commit != commit:
        raise ConflictError(f"tag {tag} exists at {tag_commit}, not packaging commit {commit}")
    info = release_info(runner, repo, tag)
    existing = {a["name"]: a for a in (info or {}).get("assets", [])}
    expected = {a.name for a in assets}
    unexpected = sorted(set(existing) - expected)
    if unexpected:
        raise ConflictError(f"release {tag} has unexpected assets: {unexpected}")
    if info is not None and not info.get("isDraft", False):
        missing = sorted(expected - set(existing))
        if missing:
            raise ConflictError(
                f"release {tag} is already published without {missing}; "
                "issue a new version instead of modifying it"
            )
    to_check: list[str] = []
    to_upload: list[str] = []
    for a in assets:
        (to_check if a.name in existing else to_upload).append(a.name)
    return {
        "create_release": info is None,
        "draft": bool(info and info.get("isDraft")),
        "already_published": bool(info and not info.get("isDraft")),
        "verify_existing": to_check,
        "upload": to_upload,
    }


def publish(
    runner: Runner,
    repo: str,
    tag: str,
    commit: str,
    assets: list[Asset],
    notes: Path,
    *,
    dry_run: bool,
    replace_draft_notes: bool = False,
) -> dict[str, Any]:
    for a in assets:
        if sha256_file(a.path) != a.sha256:
            raise IntegrityError(f"{a.path} no longer matches its verified hash")
    steps = plan(runner, repo, tag, commit, assets)
    if dry_run:
        return {"dry_run": True, **steps}
    version = tag.removeprefix("v")
    product = config.PRODUCT_VERSION_RE.fullmatch(version)
    stable = product is not None and product["n"] is None
    title = f"Celeste {version}" if product is not None else f"Cartes du Ciel {tag}"
    by_name = {a.name: a for a in assets}
    with tempfile.TemporaryDirectory() as tmp:
        tmpdir = Path(tmp)
        for name in steps["verify_existing"]:
            got = sha256_file(_download(runner, repo, tag, name, tmpdir))
            if got != by_name[name].sha256:
                raise ConflictError(
                    f"published asset {name} differs from verified bytes "
                    f"({got} != {by_name[name].sha256})"
                )
        if steps["create_release"]:
            _gh(
                runner,
                [
                    "release",
                    "create",
                    tag,
                    "--repo",
                    repo,
                    "--draft",
                    *([] if stable else ["--prerelease"]),
                    "--target",
                    commit,
                    "--title",
                    title,
                    "--notes-file",
                    str(notes),
                ],
            )
        for name in steps["upload"]:
            _gh(runner, ["release", "upload", tag, str(by_name[name].path), "--repo", repo])
        urls = {}
        verify_dir = tmpdir / "verify"
        verify_dir.mkdir()
        for a in assets:
            got = sha256_file(_download(runner, repo, tag, a.name, verify_dir))
            if got != a.sha256:
                raise IntegrityError(f"downloaded {a.name} hash {got} != verified {a.sha256}")
            urls[a.name] = f"https://github.com/{repo}/releases/download/{tag}/{a.name}"
    if not steps["already_published"]:
        visibility = ["--prerelease=false", "--latest"] if stable else []
        reviewed_notes = (
            ["--notes-file", str(notes)] if steps["draft"] and replace_draft_notes else []
        )
        _gh(
            runner,
            ["release", "edit", tag, "--repo", repo, "--draft=false", *visibility, *reviewed_notes],
        )
    if remote_tag_commit(runner, repo, tag) != commit:
        raise IntegrityError(f"tag {tag} does not point to packaging commit {commit}")
    return {"dry_run": False, **steps, "urls": urls}
