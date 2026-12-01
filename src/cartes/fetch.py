"""Fetch pinned sources, verify them, apply tracked patches, and snapshot them.

Nothing fetched here is executed. Branch heads are never followed: a source is accepted only
when its pinned ref still resolves to the pinned commit and the checkout is exactly that
commit.
"""

from __future__ import annotations

import base64
import gzip
import io
import json
import os
import re
import shutil
import sys
import tarfile
from pathlib import Path
from urllib.parse import urlsplit

from cartes.archives import download, extract_sparkle, safe_extract
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file
from cartes.locks import Archive, GitSource, Patch, UpstreamLock, VendoredBinary
from cartes.planfit_inputs import materialize_fit
from cartes.runner import Runner
from cartes.spk_download import range_loader
from cartes.spk_subset import SpkError, materialize
from cartes.svn_snapshot import materialize as materialize_svn

GIT_ENV = {
    "GIT_TERMINAL_PROMPT": "0",
    "GIT_CONFIG_NOSYSTEM": "1",
    "GIT_CONFIG_GLOBAL": "/dev/null",
    "PATH": "/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin",
    "LC_ALL": "C",
}


def _git(runner: Runner, args: list[str], cwd: Path | None = None) -> str:
    # core.hooksPath=/dev/null ensures no hook can run during checkout.
    base = ["git", "-c", "core.hooksPath=/dev/null", "-c", "protocol.file.allow=never"]
    environment = dict(GIT_ENV)
    agent = os.environ.get("SSH_AUTH_SOCK")
    if agent or sys.platform == "darwin":
        # Host source access uses only the agent; never SSH config, private files or Keychain.
        environment["GIT_SSH_COMMAND"] = (
            "/usr/bin/ssh -F /dev/null -o IgnoreUnknown=UseKeychain -o BatchMode=yes "
            "-o IdentitiesOnly=no -o IdentityFile=none -o ForwardAgent=no "
            "-o StrictHostKeyChecking=yes -o UseKeychain=no"
        )
        if agent:
            environment["SSH_AUTH_SOCK"] = agent
    token = os.environ.get("GITHUB_TOKEN") if os.environ.get("GITHUB_ACTIONS") == "true" else None
    if token:
        repository = os.environ.get("GITHUB_REPOSITORY", "")
        if (
            os.environ.get("GITHUB_SERVER_URL") != "https://github.com"
            or not re.fullmatch(
                r"[A-Za-z0-9_][A-Za-z0-9_.-]*/[A-Za-z0-9_][A-Za-z0-9_.-]*", repository
            )
            or len(token) > 4096
            or not re.fullmatch(r"[A-Za-z0-9_.-]+", token)
        ):
            raise IntegrityError("invalid same-repository workflow authentication context")
        authorization = base64.b64encode(("x-access-token:" + token).encode()).decode()
        environment.update(
            GIT_CONFIG_COUNT="1",
            GIT_CONFIG_KEY_0=f"http.https://github.com/{repository}.git.extraheader",
            GIT_CONFIG_VALUE_0="AUTHORIZATION: basic " + authorization,
        )
    elif agent:
        # Canonical HTTPS sources remain accessible to operators through their
        # existing SSH agent. No private key file or Keychain is consulted.
        environment.update(
            GIT_CONFIG_COUNT="1",
            GIT_CONFIG_KEY_0="url.ssh://git@github.com/.insteadOf",
            GIT_CONFIG_VALUE_0="https://github.com/",
        )
    return runner.run(base + args, cwd=cwd, env=environment).stdout


def resolve_remote_ref(runner: Runner, url: str, ref: str) -> str:
    """Return the commit a remote ref points to, peeling annotated tags."""
    out = _git(runner, ["ls-remote", "--", url, ref, f"{ref}^{{}}"])
    refs: dict[str, str] = {}
    for line in out.splitlines():
        sha, _, name = line.partition("\t")
        refs[name.strip()] = sha.strip()
    commit = refs.get(f"{ref}^{{}}") or refs.get(ref)
    if not commit:
        raise IntegrityError(f"{url} no longer has ref {ref}")
    return commit


def fetch_git(runner: Runner, src: GitSource, dest: Path, *, check_remote_ref: bool = True) -> None:
    """Materialize src at exactly src.commit in dest, with a pristine worktree."""
    if check_remote_ref:
        remote_commit = resolve_remote_ref(runner, src.url, src.ref)
        if remote_commit != src.commit:
            raise IntegrityError(
                f"{src.name}: {src.ref} now resolves to {remote_commit}, "
                f"but the lock pins {src.commit}; update the lock through a reviewed PR"
            )
    if not (dest / ".git").is_dir():
        dest.mkdir(parents=True, exist_ok=True)
        _git(runner, ["init", "--quiet"], cwd=dest)
        _git(runner, ["remote", "add", "origin", src.url], cwd=dest)
    _git(runner, ["fetch", "--quiet", "--depth", "1", "--no-tags", "origin", src.commit], cwd=dest)
    _git(runner, ["checkout", "--quiet", "--force", "--detach", src.commit], cwd=dest)
    _git(runner, ["clean", "-ffdxq"], cwd=dest)
    head = _git(runner, ["rev-parse", "HEAD"], cwd=dest).strip()
    if head != src.commit:
        raise IntegrityError(f"{src.name}: checkout is {head}, expected {src.commit}")
    status = _git(runner, ["status", "--porcelain", "--ignored", "--untracked-files=all"], cwd=dest)
    if status.strip():
        raise IntegrityError(f"{src.name}: checkout is not pristine:\n{status}")


def verify_license_files(src: GitSource, tree: Path) -> None:
    missing = [f for f in src.license_files if not (tree / f).is_file()]
    if missing:
        raise IntegrityError(f"{src.name}: license files missing: {', '.join(missing)}")


def verify_vendored(vendored: tuple[VendoredBinary, ...], trees: dict[str, Path]) -> None:
    for item in vendored:
        path = trees[item.source] / item.path
        if not path.is_file():
            raise IntegrityError(f"vendored binary missing: {item.source}:{item.path}")
        actual = sha256_file(path)
        if actual != item.sha256:
            raise IntegrityError(
                f"vendored binary changed: {item.source}:{item.path}\n"
                f"  expected {item.sha256}\n  actual   {actual}"
            )


def check_patch_set(patches: tuple[Patch, ...], patch_dir: Path) -> None:
    """The patches directory must contain exactly the locked patches with locked hashes."""
    present = sorted(p.name for p in patch_dir.glob("*.patch")) if patch_dir.is_dir() else []
    locked = [p.file for p in patches]
    if present != locked:
        extra = sorted(set(present) - set(locked))
        missing = sorted(set(locked) - set(present))
        raise IntegrityError(f"patch set mismatch; untracked: {extra}, missing: {missing}")
    for p in patches:
        actual = sha256_file(patch_dir / p.file)
        if actual != p.sha256:
            raise IntegrityError(f"patch {p.file} hash {actual} does not match lock {p.sha256}")


def apply_patches(
    runner: Runner, patches: tuple[Patch, ...], patch_dir: Path, name: str, tree: Path
) -> None:
    for p in patches:  # already validated as sorted
        if p.applies_to != name:
            continue
        path = patch_dir / p.file
        _git(runner, ["apply", "--check", "--whitespace=nowarn", str(path)], cwd=tree)
        _git(runner, ["apply", "--whitespace=nowarn", str(path)], cwd=tree)


def git_snapshot(runner: Runner, tree: Path, commit: str, prefix: str, dest: Path) -> str:
    """Write a deterministic .tar.gz of the pristine commit and return its SHA-256."""
    tar_path = dest.with_suffix("")  # strip .gz
    tar_path.unlink(missing_ok=True)
    runner.run(
        [
            "git",
            "-c",
            "core.hooksPath=/dev/null",
            "archive",
            "--format=tar",
            f"--prefix={prefix}/",
            f"--output={tar_path}",
            commit,
        ],
        cwd=tree,
        env=GIT_ENV,
    )
    _gzip_deterministic(tar_path, dest)
    tar_path.unlink()
    return sha256_file(dest)


def _gzip_deterministic(src: Path, dest: Path) -> None:
    with (
        src.open("rb") as fin,
        dest.open("wb") as raw,
        gzip.GzipFile(filename="", mode="wb", fileobj=raw, mtime=0, compresslevel=9) as gz,
    ):
        while chunk := fin.read(1 << 20):
            gz.write(chunk)


def tree_tarball(tree: Path, dest: Path, prefix: str) -> str:
    """Deterministic uncompressed tar of a worktree (excluding .git); returns SHA-256."""
    entries: list[Path] = []
    for root, dirs, files in os.walk(tree):
        dirs[:] = sorted(d for d in dirs if d != ".git")
        rel_root = Path(root)
        entries.extend(rel_root / d for d in dirs)
        entries.extend(rel_root / f for f in sorted(files))
    entries.sort(key=lambda p: p.relative_to(tree).as_posix())
    buf_path = dest.with_name(dest.name + ".partial")
    with tarfile.open(buf_path, "w", format=tarfile.PAX_FORMAT) as tf:
        for path in entries:
            rel = path.relative_to(tree).as_posix()
            info = tf.gettarinfo(str(path), arcname=f"{prefix}/{rel}")
            info.mtime = 0
            info.uid = info.gid = 0
            info.uname = info.gname = ""
            if info.isfile():
                with path.open("rb") as fh:
                    tf.addfile(info, fh)
            elif info.isdir() or info.issym():
                if info.issym():
                    target = path.readlink()
                    resolved = (path.parent / target).resolve()
                    if target.is_absolute() or tree.resolve() not in resolved.parents:
                        raise IntegrityError(f"symlink escapes source tree: {rel} -> {target}")
                tf.addfile(info, io.BytesIO(b""))
            else:
                raise IntegrityError(f"unsupported file type in source tree: {rel}")
    buf_path.replace(dest)
    return sha256_file(dest)


def fetch_archives(archives: tuple[Archive, ...], cache: Path, tree_root: Path) -> dict[str, str]:
    """Download, verify, and safely extract locked archives. Returns name -> sha256."""
    hashes: dict[str, str] = {}
    for a in archives:
        if a.format == "svn-snapshot":
            base = tree_root.resolve()
            recipe_path = tree_root / a.recipe
            destination = tree_root / a.extract_to
            if any(base not in path.resolve().parents for path in (recipe_path, destination)):
                raise IntegrityError("SVN recipe/output must stay within the source tree")
            if sha256_file(recipe_path) != a.recipe_sha256:
                raise IntegrityError("SVN recipe hash does not match the lock")
            plan = json.loads(recipe_path.read_text())
            if plan.get("source_url") != a.url or plan.get("sha256") != a.sha256:
                raise IntegrityError("SVN recipe URL/output hash does not match the lock")
            file = cache / f"{a.name}-{a.version}-{a.sha256[:12]}"
            materialize_svn(plan, cache / a.name / "files", file)
            safe_extract(file, destination, a.sha256)
            hashes[a.name] = a.sha256
            continue
        if a.format in ("spk-subset", "planfit"):
            base = tree_root.resolve()
            paths = [tree_root / a.recipe, tree_root / a.extract_to]
            if any(base not in path.resolve().parents for path in paths):
                raise IntegrityError("numeric recipe/output must stay within the source tree")
            recipe_path, output = paths
            if sha256_file(recipe_path) != a.recipe_sha256:
                raise IntegrityError("numeric recipe hash does not match the lock")
            plan = json.loads(recipe_path.read_text())
            if plan.get("source_url") != a.url or plan.get("sha256") != a.sha256:
                raise IntegrityError("numeric recipe URL/output hash does not match the lock")
            try:
                if a.format == "planfit":
                    materialize_fit(plan, recipe_path.parent, cache / a.name, output)
                else:
                    materialize(
                        plan, range_loader(a.url, plan["source_size"], cache / a.name), output
                    )
            except (SpkError, KeyError, TypeError) as exc:
                raise IntegrityError(f"{a.name}: invalid {a.format} input: {exc}") from exc
            hashes[a.name] = a.sha256
            continue
        if a.format not in ("archive", "sparkle-framework"):
            raise IntegrityError(f"unsupported input format: {a.format}")
        file = download(a.url, cache / f"{a.name}-{a.version}-{a.sha256[:12]}", a.sha256)
        destination = tree_root / a.extract_to
        if a.format == "sparkle-framework":
            if tree_root.resolve() not in destination.resolve().parents:
                raise IntegrityError("Sparkle runtime must stay within the source inputs")
            extract_sparkle(file, destination, a.sha256)
        else:
            safe_extract(file, destination, a.sha256)
        hashes[a.name] = a.sha256
    return hashes


def fetch_all(
    runner: Runner, lock: UpstreamLock, repo_root: Path, workdir: Path
) -> dict[str, Path]:
    """Fetch every locked git source into workdir/sources/<name> and verify it."""
    trees: dict[str, Path] = {}
    for src in lock.sources:
        tree = workdir / "sources" / src.name
        fetch_git(runner, src, tree)
        verify_license_files(src, tree)
        trees[src.name] = tree
    verify_vendored(lock.vendored, trees)
    check_patch_set(lock.patches, repo_root / "patches")
    return trees


def archive_source_snapshots(
    archives: tuple[Archive, ...], cache: Path, snapshots: Path
) -> dict[str, Path]:
    """Keep byte-exact upstream release archives for the corresponding-source bundle."""
    snapshots.mkdir(parents=True, exist_ok=True)
    outputs: dict[str, Path] = {}
    names: set[str] = {path.name for path in snapshots.iterdir()}
    for archive in archives:
        if archive.format not in ("archive", "svn-snapshot"):
            continue
        name = (
            f"{archive.name}-{archive.version}.tar"
            if archive.format == "svn-snapshot"
            else Path(urlsplit(archive.url).path).name
        )
        if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]+", name) or name in names:
            raise IntegrityError("missing, unsafe or colliding source archive filename")
        names.add(name)
        original = cache / f"{archive.name}-{archive.version}-{archive.sha256[:12]}"
        if not original.is_file() or sha256_file(original) != archive.sha256:
            raise IntegrityError(f"source archive hash is missing or changed: {archive.name}")
        output = snapshots / name
        shutil.copyfile(original, output)
        output.chmod(0o644)
        outputs[archive.name] = output
    return outputs
