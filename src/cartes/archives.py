"""Hash-verified downloads and archive extraction that rejects unsafe members."""

from __future__ import annotations

import shutil
import stat
import tarfile
import tempfile
import urllib.request
import zipfile
from pathlib import Path, PurePosixPath

from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file

MAX_MEMBERS = 200_000


def download(url: str, dest: Path, sha256: str, *, timeout: float = 120) -> Path:
    """Download url to dest unless an identical file exists; verify the hash either way."""
    if not url.startswith("https://"):
        raise IntegrityError(f"refusing non-HTTPS download {url}")
    if dest.is_file() and sha256_file(dest) == sha256:
        return dest
    dest.parent.mkdir(parents=True, exist_ok=True)
    partial = dest.with_name(dest.name + ".partial")
    req = urllib.request.Request(url, headers={"User-Agent": "cartes-release-tooling"})  # noqa: S310
    with urllib.request.urlopen(req, timeout=timeout) as resp, partial.open("wb") as fh:  # noqa: S310
        while chunk := resp.read(1 << 20):
            fh.write(chunk)
    actual = sha256_file(partial)
    if actual != sha256:
        partial.unlink()
        raise IntegrityError(f"hash mismatch for {url}\n  expected {sha256}\n  actual   {actual}")
    partial.replace(dest)
    return dest


def verify_hash(path: Path, sha256: str) -> None:
    actual = sha256_file(path)
    if actual != sha256:
        raise IntegrityError(f"hash mismatch for {path}\n  expected {sha256}\n  actual   {actual}")


def _check_member_name(name: str) -> PurePosixPath:
    if not name or "\x00" in name or "\\" in name:
        raise IntegrityError(f"archive member has an invalid name: {name!r}")
    p = PurePosixPath(name)
    if p.is_absolute() or any(part == ".." for part in p.parts):
        raise IntegrityError(f"archive member escapes the destination: {name!r}")
    return p


def safe_extract(archive: Path, dest: Path, sha256: str) -> list[str]:
    """Verify the archive hash, then extract only regular files and directories.

    Symlinks, hard links, devices, FIFOs, absolute paths and '..' components are rejected
    before anything is written. Returns the sorted list of extracted member names.
    """
    verify_hash(archive, sha256)
    dest.mkdir(parents=True, exist_ok=True)
    if tarfile.is_tarfile(archive):
        return _extract_tar(archive, dest)
    if zipfile.is_zipfile(archive):
        return _extract_zip(archive, dest)
    raise IntegrityError(f"unsupported archive format: {archive}")


def extract_sparkle(archive: Path, destination: Path, sha256: str) -> None:
    """Extract the release framework, license, and signing tools."""
    verify_hash(archive, sha256)
    if destination.is_symlink():
        raise IntegrityError("Sparkle extraction destination is a symlink")
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination.parent) as temporary:
        root = Path(temporary) / "sparkle-runtime"
        root.mkdir()
        framework = root / "Sparkle.framework"
        with tarfile.open(archive, "r:xz") as source:
            members = []
            for member in source.getmembers():
                name = _check_member_name(member.name)
                if name.as_posix() in ("bin/generate_keys", "bin/sign_update"):
                    if not member.isfile():
                        raise IntegrityError(f"Sparkle signing tool must be a regular file: {name}")
                    members.append(member)
                    continue
                if not name.parts or name.parts[0] not in ("Sparkle.framework", "LICENSE"):
                    continue
                if not (member.isfile() or member.isdir() or member.issym()):
                    raise IntegrityError(f"unsupported Sparkle member type: {member.name}")
                members.append(member)
            try:
                source.extractall(root, members=members, filter="data")
            except tarfile.FilterError as error:
                raise IntegrityError("unsafe Sparkle framework archive") from error
        if not (framework / "Versions/B/Sparkle").is_file() or not (root / "LICENSE").is_file():
            raise IntegrityError("Sparkle framework or license is missing")
        for path in framework.rglob("*"):
            if path.is_symlink() and not path.resolve().is_relative_to(framework.resolve()):
                raise IntegrityError(f"Sparkle framework link leaves its bundle: {path.name}")
        if destination.exists():
            shutil.rmtree(destination)
        root.replace(destination)


def _extract_tar(archive: Path, dest: Path) -> list[str]:
    with tarfile.open(archive, "r:*") as tf:
        members = tf.getmembers()
        if len(members) > MAX_MEMBERS:
            raise IntegrityError(f"{archive} has too many members")
        for m in members:
            _check_member_name(m.name)
            if not (m.isfile() or m.isdir()):
                raise IntegrityError(f"{archive}: unsupported member type for {m.name!r}")
        tf.extractall(dest, filter="data")
    return sorted(m.name for m in members if m.isfile())


def _extract_zip(archive: Path, dest: Path) -> list[str]:
    names: list[str] = []
    with zipfile.ZipFile(archive) as zf:
        infos = zf.infolist()
        if len(infos) > MAX_MEMBERS:
            raise IntegrityError(f"{archive} has too many members")
        for info in infos:
            _check_member_name(info.filename)
            mode = info.external_attr >> 16
            if mode and stat.S_IFMT(mode) not in (0, stat.S_IFREG, stat.S_IFDIR):
                raise IntegrityError(f"{archive}: unsupported member type for {info.filename!r}")
        for info in infos:
            target = dest.joinpath(*_check_member_name(info.filename).parts)
            if info.is_dir():
                target.mkdir(parents=True, exist_ok=True)
                continue
            target.parent.mkdir(parents=True, exist_ok=True)
            with zf.open(info) as src, target.open("wb") as out:
                while chunk := src.read(1 << 20):
                    out.write(chunk)
            names.append(info.filename)
    return sorted(names)
