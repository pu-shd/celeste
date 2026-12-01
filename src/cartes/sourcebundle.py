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
        ".reuse/known-exceptions.json",
        "config/scancode-known-exceptions.json",
        "data/known-pending.json",
        "docs/provenance/rights-review-ledger.json",
        "data/ephemerides/sun-de440s.json",
        "data/sources/geonames/snapshot.json",
        "data/sources/geonames/cities15000.zip",
        "data/stars/default-inputs.json",
        "data/stars/catalogs.json",
        "tools/data_pipeline/constellation_geometry.py",
        "tools/data_pipeline/earth_orientation.py",
        "tools/data_pipeline/comet_samples.py",
        "tools/doc/navceleste-release-notes.txt",
        "tools/doc/navceleste-release-notes.txt.license",
        "tools/doc/navceleste-varobs.html",
        "tools/stage-docs.sh",
        "tools/data_pipeline/earthmaps.py",
        "data/images/earth.json",
        "CHANGES.md",
        "LICENSES/Font-exception-2.0.txt",
        "data/font-source.json",
        "data/gaia-density-input.json",
        "data/gaia-milkyway.json",
        "data/image-policy-evidence.json",
        "data/images/planets.json",
        "data/sources/blue-marble-200407.jpg",
        "data/sources/freefont/fonts-freefont_20120503-4.debian.tar.xz",
        "data/sources/freefont/fonts-freefont_20120503-4.dsc",
        "data/sources/freefont/fonts-freefont_20120503.orig.tar.xz",
        "data/sources/gaia-dr3-density-order6.csv",
        "data/sources/planets/ariel.jpg",
        "data/sources/planets/callisto.jpg",
        "data/sources/planets/charon.jpg",
        "data/sources/planets/deimos.jpg",
        "data/sources/planets/dione.jpg",
        "data/sources/planets/earth.jpg",
        "data/sources/planets/enceladus.jpg",
        "data/sources/planets/europa.jpg",
        "data/sources/planets/ganymede.jpg",
        "data/sources/planets/hyperion.jpg",
        "data/sources/planets/iapetus.jpg",
        "data/sources/planets/io.jpg",
        "data/sources/planets/jupiter.jpg",
        "data/sources/planets/mars.jpg",
        "data/sources/planets/mercury.jpg",
        "data/sources/planets/mimas.jpg",
        "data/sources/planets/miranda.jpg",
        "data/sources/planets/moon.jpg",
        "data/sources/planets/neptune.jpg",
        "data/sources/planets/oberon.jpg",
        "data/sources/planets/phobos.jpg",
        "data/sources/planets/pluto.jpg",
        "data/sources/planets/rhea.jpg",
        "data/sources/planets/saturn.jpg",
        "data/sources/planets/saturn_ring.png",
        "data/sources/planets/sun-0.jpg",
        "data/sources/planets/sun.jpg",
        "data/sources/planets/tethys.jpg",
        "data/sources/planets/titan.jpg",
        "data/sources/planets/titania.jpg",
        "data/sources/planets/triton.jpg",
        "data/sources/planets/umbriel.jpg",
        "data/sources/planets/uranus.jpg",
        "data/sources/planets/venus.jpg",
        "docs/provenance/planet-textures.md",
        "tools/data_pipeline/gaia_density.py",
        "tools/data_pipeline/planet_textures.py",
    ),
    "lazarus": ("lcl/forms.pp", "ide/lazarus.pp"),
    "fpc": ("compiler/pp.pas", "compiler/COPYING.txt", "rtl/COPYING.FPC", "rtl/COPYING.txt"),
    "archive:openssl": ("Configure", "LICENSE.txt", "crypto/evp/evp_lib.c"),
    "archive:xplanet": ("configure", "COPYING", "src/xplanet.cpp"),
    "archive:jpeg": ("configure", "README", "jpeglib.h"),
    "archive:libpng": ("configure", "LICENSE", "png.h"),
    "archive:autoconf-aux": ("configure", "COPYING", "COPYINGv3", "COPYING.EXCEPTION"),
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
                sizes = {
                    "/".join(PurePosixPath(m.name).parts[1:]): m.size
                    for m in nested.getmembers()
                    if m.isfile()
                }
                if any(sizes.get(name) == 0 for name in REQUIRED[key]):
                    raise IntegrityError(f"source component {key} has empty required source")
                absent = set(REQUIRED[key]) - files
                if absent:
                    raise IntegrityError(
                        f"source component {key} lacks required files: {sorted(absent)}"
                    )
    except (KeyError, TypeError, ValueError, tarfile.TarError) as error:
        raise IntegrityError(f"invalid source manifest or snapshot: {error}") from error
