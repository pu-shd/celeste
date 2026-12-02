"""Distribution packaging: notarization zip, DMG, source archive, notices, checksums."""

from __future__ import annotations

import gzip
import io
import json
import shutil
import tarfile
import tempfile
from collections.abc import Iterator
from contextlib import contextmanager
from pathlib import Path

from cartes import appbundle, branding, config, sourcebundle
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file
from cartes.locks import UpstreamLock
from cartes.runner import Runner

README = """{product} {version} for macOS ({arch})

This is an independent macOS build of SkyChart by Patrick Chevalley
(https://www.ap-i.net/skychart). It is not an official upstream release.

Install: drag the "{folder}" folder onto the Applications link, then open
"{folder}/{main_bundle}". Keep the folder together: the application loads its
libraries and data from the folder that contains it.

The combined application is distributed under GPL-3.0-or-later. Full component
license texts and credits are inside "{folder}/LICENSES" and "NOTICES.txt".
Source code, patches and build scripts accompany the candidate as {source_name}.
"""


def dist_names(
    version: str, arch: str, *, identity: branding.Identity | None = None
) -> dict[str, str]:
    config.parse_version(version)
    if config.PRODUCT_VERSION_RE.fullmatch(version):
        if identity is None or identity.version != version:
            raise IntegrityError("product artifact names require the matching canonical identity")
        prefix = identity.slug
    else:
        prefix = "cartes-du-ciel"
    base = f"{prefix}-{version}"
    return {
        "dmg": f"{base}-macos-{arch}.dmg",
        "source": f"{base}-source.tar.gz",
        "notices": f"{base}-LICENSE-NOTICES.txt",
        "sbom": f"{base}-macos-{arch}-sbom.spdx.json",
        "sums": f"{base}-macos-{arch}-SHA256SUMS.txt",
    }


PRODUCT_README = """{product} {version} for macOS ({arch})

{product} is a modified version of SkyChart; not endorsed by its authors.
{attribution}
Upstream source version: {upstream}.

Install: drag the "{folder}" folder onto the Applications link, then open
"{folder}/{main_bundle}". Keep the folder together: the application loads its
libraries and data from the folder that contains it.

The combined application is distributed under GPL-3.0-or-later. Full component
license texts and credits are inside "{folder}/LICENSES" and "NOTICES.txt".
Source code, patches and build scripts accompany the candidate as {source_name}.
Support and source requests: {support_url}
"""


PRODUCT_APP_README = """{product} {version} for macOS ({arch})

{attribution}
Upstream source version: {upstream}.

Drag {main_bundle} onto the Applications link. Then open it in Applications.

The combined application is distributed under GPL-3.0-or-later. Full component
license texts and credits are in Contents/Resources/LICENSES and NOTICES.txt.
Source code, patches and build scripts accompany the candidate as {source_name}.
Support and source requests: {support_url}
"""


def dmg_readme(identity: branding.Identity, version: str, arch: str, source_name: str) -> str:
    config.parse_version(version)
    if arch != "arm64" or (identity.version is not None and identity.version != version):
        raise IntegrityError("DMG README differs from the canonical candidate identity")
    if config.PRODUCT_VERSION_RE.fullmatch(version) and identity.version is None:
        raise IntegrityError("product DMG README requires canonical version metadata")
    values = dict(
        product=identity.name,
        folder=identity.name,
        main_bundle=identity.applications[0].bundle_name,
        version=version,
        arch=arch,
        source_name=source_name,
        attribution=identity.constants["AboutAttribution"],
        upstream=identity.constants.get("ProductUpstreamVersion", "historical candidate"),
        support_url=identity.constants["ProductSupportURL"],
    )
    template = PRODUCT_README if identity.version else README
    if appbundle.enabled(version):
        template = PRODUCT_APP_README
    return template.format(**values)


def notarization_zip(runner: Runner, dist: Path, dest: Path) -> Path:
    dest.unlink(missing_ok=True)
    runner.run(
        ["/usr/bin/ditto", "-c", "-k", "--sequesterRsrc", "--keepParent", str(dist), str(dest)]
    )
    return dest


def create_dmg(
    runner: Runner,
    dist: Path,
    dest: Path,
    version: str,
    arch: str,
    source_name: str,
    *,
    identity: branding.Identity | None = None,
) -> Path:
    standalone = appbundle.enabled(version)
    if not standalone:
        identity = (
            branding.validate_distribution(dist)
            if (dist / branding.IDENTITY_FILENAME).exists()
            else None
        )
    if standalone and identity is None:
        raise IntegrityError("standalone DMG requires the canonical product identity")
    item = appbundle.packaged_app(dist, identity) if standalone and identity else dist
    folder = identity.name if identity else dist.name
    main_bundle = identity.applications[0].bundle_name if identity else "skychart.app"
    with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
        staging = Path(tmp) / "staging"
        staging.mkdir()
        runner.run(
            ["/usr/bin/ditto", str(item), str(staging / (item.name if standalone else folder))]
        )
        (staging / "Applications").symlink_to("/Applications")
        (staging / "README.txt").write_text(
            dmg_readme(identity, version, arch, source_name)
            if identity
            else README.format(
                product=dist.name,
                folder=folder,
                main_bundle=main_bundle,
                version=version,
                arch=arch,
                source_name=source_name,
            )
        )
        dest.unlink(missing_ok=True)
        runner.run(
            [
                "/usr/bin/hdiutil",
                "create",
                "-volname",
                f"{folder} {version}",
                "-srcfolder",
                str(staging),
                "-fs",
                "HFS+",
                "-format",
                "UDZO",
                "-imagekey",
                "zlib-level=9",
                "-ov",
                str(dest),
            ]
        )
    if not dest.is_file():
        raise IntegrityError(f"hdiutil did not produce {dest}")
    return dest


@contextmanager
def mounted(runner: Runner, dmg: Path) -> Iterator[Path]:
    with tempfile.TemporaryDirectory() as mnt:
        runner.run(
            [
                "/usr/bin/hdiutil",
                "attach",
                "-nobrowse",
                "-readonly",
                "-noautoopen",
                "-mountpoint",
                mnt,
                str(dmg),
            ]
        )
        try:
            yield Path(mnt)
        finally:
            runner.run(["/usr/bin/hdiutil", "detach", mnt], check=False)


def license_notices(lock: UpstreamLock, trees: dict[str, Path]) -> str:
    parts = [
        "License notices for this independent macOS build of SkyChart / Cartes du Ciel.",
        "Full corresponding source accompanies this candidate archive.",
        "",
    ]
    for src in lock.sources:
        for rel in src.license_files:
            text = (trees[src.name] / rel).read_text(errors="replace")
            parts += ["=" * 78, f"{src.name}: {rel}", "=" * 78, text, ""]
    parts += ["=" * 78, "Pinned archive dependencies", "=" * 78]
    for source in lock.raw["archives"]:
        parts.append(
            f"- {source['name']} {source['version']}: {source['license']}\n"
            f"  Source: {source['url']}\n  SHA-256: {source['sha256']}"
        )
        if "recipe" in source:
            parts.append(f"  Recipe: {source['recipe']} SHA-256: {source['recipe_sha256']}")
    parts += ["=" * 78, "Vendored prebuilt binaries", "=" * 78]
    for v in lock.raw["vendored_binaries"]:
        parts.append(
            f"- {v['path']}: {v['contents']}\n  License: {v['license']}\n"
            f"  Source: {v['corresponding_source']}"
        )
    return "\n".join(parts) + "\n"


def _reset(info: tarfile.TarInfo) -> tarfile.TarInfo:
    info.mtime = 0
    info.uid = info.gid = 0
    info.uname = info.gname = ""
    return info


def source_archive(
    dest: Path,
    version: str,
    snapshots: dict[str, Path],
    packaging: Path,
    notices: Path,
    *,
    identity: branding.Identity | None = None,
) -> Path:
    """Bundle upstream snapshots, the packaging repository snapshot, and notices."""
    prefix = dist_names(version, "arm64", identity=identity)["source"].removesuffix(".tar.gz")
    manifest = (
        json.dumps(sourcebundle.inventory(snapshots, prefix), sort_keys=True, indent=2).encode()
        + b"\n"
    )
    members = {f"{prefix}/upstream/{p.name}": p for p in snapshots.values()}
    members[f"{prefix}/packaging/{packaging.name}"] = packaging
    members[f"{prefix}/LICENSE-NOTICES.txt"] = notices
    partial = dest.with_name(dest.name + ".partial")
    with (
        partial.open("wb") as stream,
        gzip.GzipFile(filename="", mode="wb", fileobj=stream, mtime=0, compresslevel=9) as gz,
        tarfile.open(fileobj=gz, mode="w", format=tarfile.PAX_FORMAT) as tf,
    ):
        info = _reset(tarfile.TarInfo(f"{prefix}/SOURCE-MANIFEST.json"))
        info.size = len(manifest)
        info.mode = 0o644
        tf.addfile(info, io.BytesIO(manifest))
        for arcname in sorted(members):
            tf.add(members[arcname], arcname=arcname, filter=_reset)
    partial.replace(dest)
    check_source_archive(dest, prefix, set(members) | {f"{prefix}/SOURCE-MANIFEST.json"})
    return dest


def check_source_archive(path: Path, prefix: str, expected: set[str]) -> None:
    with tarfile.open(path, "r:gz") as tf:
        members = tf.getmembers()
        names = [m.name for m in members]
        if len(names) != len(set(names)):
            raise IntegrityError("duplicate source archive member")
        if any(not m.isfile() for m in members) or set(names) != expected:
            raise IntegrityError(
                f"source archive contents mismatch: {sorted(set(names) ^ expected)}"
            )
        if f"{prefix}/LICENSE-NOTICES.txt" not in names:
            raise IntegrityError("source archive lacks license notices")
        if f"{prefix}/SOURCE-MANIFEST.json" not in names:
            raise IntegrityError("source archive lacks source manifest")
        sourcebundle.check(tf, prefix)


def checksums(files: list[Path], dest: Path) -> Path:
    lines = [f"{sha256_file(f)}  {f.name}" for f in sorted(files, key=lambda p: p.name)]
    dest.write_text("\n".join(lines) + "\n")
    return dest


def copy_into(src: Path, dest_dir: Path) -> Path:
    dest_dir.mkdir(parents=True, exist_ok=True)
    out = dest_dir / src.name
    shutil.copy2(src, out)
    return out


def copy_prepared_legal_assets(inputs: dict[str, Path], destination: Path) -> dict[str, Path]:
    """Retain the already gated complete source/notices/legal bundle for final assets."""
    result = {}
    for output, key in (
        ("notices", "source_notices"),
        ("source", "source_archive"),
        ("legal_archive", "legal_archive"),
    ):
        source = inputs.get(key)
        if source is None or not source.is_file() or not source.stat().st_size:
            raise IntegrityError("missing prepared legal asset: " + key)
        result[output] = copy_into(source, destination)
    return result
