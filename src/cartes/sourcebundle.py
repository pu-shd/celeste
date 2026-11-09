"""Validate complete corresponding-source bundles without executing their contents."""

from __future__ import annotations

import hashlib
import json
import tarfile
from pathlib import Path, PurePosixPath
from typing import Any

from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file

REQUIRED = {
    "skychart": (
        "skychart/cdc.lpr",
        "data/PROVENANCE.json",
        "data/install-sources.json",
        "tools/data_pipeline/earthmaps.py",
        "data/images/earth.json",
    ),
    "lazarus": ("lcl/forms.pp", "ide/lazarus.pp"),
    "fpc": ("compiler/pp.pas", "compiler/COPYING.txt", "rtl/COPYING.FPC", "rtl/COPYING.txt"),
    "archive:openssl": ("Configure", "LICENSE.txt", "crypto/evp/evp_lib.c"),
    "archive:xplanet": ("configure", "COPYING", "src/xplanet.cpp"),
    "archive:jpeg": ("configure", "README", "jpeglib.h"),
    "archive:libpng": ("configure", "LICENSE", "png.h"),
}


def inventory(snapshots: dict[str, Path], prefix: str) -> dict[str, Any]:
    normalized = {key.removeprefix("snapshot:"): value for key, value in snapshots.items()}
    missing = REQUIRED.keys() - normalized.keys()
    if missing:
        raise IntegrityError(f"required source components missing: {sorted(missing)}")
    if len(normalized) != len(snapshots) or len({p.name for p in normalized.values()}) != len(
        normalized
    ):
        raise IntegrityError("duplicate source component or archive name")
    return {
        "schema_version": 1,
        "components": {
            key: {"path": f"{prefix}/upstream/{path.name}", "sha256": sha256_file(path)}
            for key, path in sorted(normalized.items())
        },
    }


def check(archive: tarfile.TarFile, prefix: str) -> None:
    stream = archive.extractfile(f"{prefix}/SOURCE-MANIFEST.json")
    if stream is None:
        raise IntegrityError("source archive lacks source manifest")
    try:
        doc = json.load(stream)
        components = doc["components"]
        if doc["schema_version"] != 1 or not isinstance(components, dict):
            raise ValueError("invalid source manifest")
        missing = REQUIRED.keys() - components.keys()
        if missing:
            raise IntegrityError(f"required source components missing: {sorted(missing)}")
        paths = [row["path"] for row in components.values()]
        if len(set(paths)) != len(paths):
            raise IntegrityError("duplicate component paths")
        actual = {m.name for m in archive.getmembers() if m.name.startswith(prefix + "/upstream/")}
        if set(paths) != actual:
            raise IntegrityError("source component inventory mismatch")
        for key, row in components.items():
            payload = archive.extractfile(row["path"])
            if payload is None:
                raise IntegrityError(f"missing source component: {key}")
            hasher = hashlib.sha256()
            while block := payload.read(1024 * 1024):
                hasher.update(block)
            digest = hasher.hexdigest()
            if digest != row["sha256"]:
                raise IntegrityError(f"source component digest mismatch: {key}")
            if key not in REQUIRED:
                continue
            payload.seek(0)
            with tarfile.open(fileobj=payload, mode="r:*") as nested:
                names = [m.name for m in nested.getmembers()]
                if any(
                    PurePosixPath(n).is_absolute() or ".." in PurePosixPath(n).parts for n in names
                ):
                    raise IntegrityError(f"unsafe source component paths: {key}")
                files = {
                    "/".join(PurePosixPath(m.name).parts[1:])
                    for m in nested.getmembers()
                    if m.isfile()
                }
                absent = set(REQUIRED[key]) - files
                if absent:
                    raise IntegrityError(
                        f"source component {key} lacks required files: {sorted(absent)}"
                    )
    except (KeyError, TypeError, ValueError, tarfile.TarError) as error:
        raise IntegrityError(f"invalid source manifest or snapshot: {error}") from error
