"""Reconstruct a deterministic, hash-pinned xplanet SVN source snapshot.

Only source bytes are downloaded; no SVN client, hook or fetched program runs.
"""

from __future__ import annotations

import re
import tarfile
from collections.abc import Callable
from pathlib import Path, PurePosixPath
from typing import Any
from urllib.parse import quote

from cartes.archives import download
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file

BASE_URL = "https://svn.code.sf.net/p/xplanet/code/!svn/bc/224/trunk/"
SHA256 = re.compile(r"[0-9a-f]{64}")
SOURCE_PATH = re.compile(r"[A-Za-z0-9_.+-]+(?:/[A-Za-z0-9_.+-]+)*")
Loader = Callable[[str, Path, str], Path]


def materialize(
    recipe: dict[str, Any], cache: Path, destination: Path, *, load: Loader = download
) -> str:
    if (
        recipe.get("schema_version") != 1
        or recipe.get("revision") != 224
        or recipe.get("base_url") != BASE_URL
    ):
        raise IntegrityError(
            "xplanet source must pin immutable SVN revision224 and its official host"
        )
    files = recipe.get("files")
    if not isinstance(files, list) or not 0 < len(files) <= 20_000:
        raise IntegrityError("empty or oversized SVN source inventory")
    seen: set[str] = set()
    for row in files:
        if not isinstance(row, dict) or set(row) != {"path", "size", "sha256"}:
            raise IntegrityError("unparsed SVN source record")
        name, size, checksum = row["path"], row["size"], row["sha256"]
        if (
            not isinstance(name, str)
            or not SOURCE_PATH.fullmatch(name)
            or any(part in {".", ".."} for part in PurePosixPath(name).parts)
            or name in seen
        ):
            raise IntegrityError("unsafe or duplicate SVN source path")
        if (
            type(size) is not int
            or not 0 <= size <= 16 * 1024 * 1024
            or not isinstance(checksum, str)
            or not SHA256.fullmatch(checksum)
        ):
            raise IntegrityError("missing or invalid SVN source identity")
        seen.add(name)
    sources: dict[str, Path] = {}
    for row in files:
        path = load(BASE_URL + quote(row["path"]), cache / row["sha256"], row["sha256"])
        if (
            not path.is_file()
            or path.is_symlink()
            or path.stat().st_size != row["size"]
            or sha256_file(path) != row["sha256"]
        ):
            raise IntegrityError("SVN source bytes differ from the recorded revision")
        sources[row["path"]] = path
    destination.parent.mkdir(parents=True, exist_ok=True)
    partial = destination.with_name(destination.name + ".partial")
    try:
        with tarfile.open(partial, "w", format=tarfile.PAX_FORMAT) as archive:
            for name, path in sorted(sources.items()):
                info = tarfile.TarInfo("xplanet-r224/" + name)
                info.size = path.stat().st_size
                info.mode = 0o644
                info.uid = info.gid = info.mtime = 0
                info.uname = info.gname = ""
                with path.open("rb") as stream:
                    archive.addfile(info, stream)
        partial.replace(destination)
    finally:
        partial.unlink(missing_ok=True)
    return sha256_file(destination)
