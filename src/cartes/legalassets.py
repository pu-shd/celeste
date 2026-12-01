"""Retain exact source legal texts and generate installed notices before sealing."""

from __future__ import annotations

import gzip
import hashlib
import io
import json
import tarfile
from pathlib import Path
from typing import Any

from cartes.errors import IntegrityError

REQUIRED = {
    "skychart": (
        "NOTICES.txt",
        ".reuse/dep5",
        "data/PROVENANCE.json",
        "data/image-policy-evidence.json",
        "CHANGES.md",
        "skychart/gpl.txt",
        "skychart/component/license.txt",
        "skychart/library/license.txt",
        "skychart/library/catalog/gpl.txt",
        "skychart/library/wcs/COPYING",
        "tools/data/Themes/src/COPYING",
        "tools/data/Themes/src/LICENSE",
        "tools/data/Themes/src/LICENSE-KDE-BREEZE-ICONS",
        "tools/data/Themes/src/LICENSE-SKYCHART-BREEZE-ICONS",
    ),
    "lazarus": (
        "COPYING.txt",
        "COPYING.GPL.txt",
        "COPYING.LGPL.txt",
        "COPYING.modifiedLGPL.txt",
        "components/PascalScript/LICENSE.md",
    ),
    "fpc": ("compiler/COPYING.txt", "rtl/COPYING.FPC", "rtl/COPYING.txt"),
}
NATIVE = {
    "openssl": ("LICENSE.txt", "AUTHORS.md"),
    "xplanet": ("COPYING", "AUTHORS", "src/libsgp4sdp4/1_COPYING"),
    "jpeg": ("README",),
    "libpng": ("LICENSE", "AUTHORS"),
    "autoconf-aux": ("COPYING", "COPYINGv3", "COPYING.EXCEPTION"),
}
REQUIRED_LICENSES = frozenset(
    {
        "GPL-3.0-or-later.txt",
        "GPL-2.0-or-later.txt",
        "LGPL-3.0-or-later.txt",
        "LGPL-2.1-or-later.txt",
        "CECILL-2.1.txt",
        "BSD-3-Clause.txt",
        "BSD-2-Clause.txt",
        "FSFULLRWD.txt",
        "LicenseRef-BGRABitmap-11.6.6-Modified-LGPL-3.0.txt",
        "MIT.txt",
        "CC-BY-SA-4.0.txt",
        "Font-exception-2.0.txt",
        "LicenseRef-JPL-Image-Use.txt",
        "LicenseRef-NASA-Media-Use.txt",
    }
)
REQUIRED_CREDITS = (
    "This application is made using RemObjects Pascal Script.",
    "https://www.remobjects.com/ps.aspx",
    "Mattia Verga",
    "OpenNGC",
    "CC-BY-SA-4.0",
    "ESA/Gaia/DPAC",
    "Gaia Multilateral Agreement",
    "V/137",
    "I/239",
    "V/50",
    "IV/27A",
    "CDS",
    "Strasbourg",
    "JPL DE440/DE441",
    "lnxp2000p2050.440",
    "Park et al.",
    "NAIF",
    "IERS",
    "USNO",
    "BIPM",
    "Minor Planet Center",
    "Fred Espenak",
    "Jean Meeus",
    "MIT",
    "LGPL-3.0-or-later",
    "SVG",
    "FreeMono",
    "Font-exception-2.0",
    "BGRABitmap",
    "Copyright 2019 Joe Drago. All rights reserved.",
)
IJG_CREDIT = "This software is based in part on the work of the Independent JPEG Group."


def _read(root: Path, path: Path) -> bytes:
    if not path.is_file() or not path.resolve().is_relative_to(root.resolve()):
        raise IntegrityError(f"missing or unsafe legal input: {path.relative_to(root)}")
    content = path.read_bytes()
    if not content.strip():
        raise IntegrityError(f"empty legal input: {path.relative_to(root)}")
    return content


def collect(sources: Path) -> dict[str, bytes]:
    payload: dict[str, bytes] = {}
    if (sources / "sparkle").is_dir():
        payload["LICENSES/sparkle/LICENSE"] = _read(sources, sources / "sparkle/LICENSE")
    for component, names in REQUIRED.items():
        for name in names:
            payload[f"LICENSES/{component}/{name}"] = _read(sources, sources / component / name)
    sky = sources / "skychart"
    licenses = sky / "LICENSES"
    if not licenses.is_dir() or not {p.name for p in licenses.iterdir()} >= REQUIRED_LICENSES:
        raise IntegrityError("required full license texts missing")
    for source in sorted(licenses.iterdir()):
        if not source.name.endswith(".txt"):
            raise IntegrityError("unexpected license input")
        payload["LICENSES/skychart/" + source.name] = _read(sources, source)
    for component, names in NATIVE.items():
        directory = sky / "native-sources" / component
        if not directory.is_dir():
            raise IntegrityError("missing native license source: " + component)
        children = list(directory.iterdir())
        if len(children) != 1 or not children[0].is_dir():
            raise IntegrityError("ambiguous native license source: " + component)
        for name in names:
            payload[f"LICENSES/{component}/{name}"] = _read(sources, children[0] / name)
    original = _read(sources, sky / "NOTICES.txt").decode("utf-8")
    if any(credit not in original for credit in REQUIRED_CREDITS):
        raise IntegrityError("source notices lack a required credit")
    try:
        recipes = json.loads(_read(sources, sky / "data/images/planets.json"))["textures"]
        if len(recipes) != 34 or len({r["path"] for r in recipes}) != 34:
            raise ValueError("texture credit inventory differs")
        expected = json.loads(
            (
                Path(__file__).resolve().parents[2] / "config/required-texture-credits.json"
            ).read_text()
        )["credits"]
        if {r["path"]: r["credit"] for r in recipes} != expected:
            raise ValueError("texture credits differ from reviewed per-product evidence")
        credits = [f"{r['path']}: {r['credit']}" for r in recipes]
        if any(not isinstance(r["credit"], str) or not r["credit"].strip() for r in recipes):
            raise ValueError("missing exact texture credit")
    except (KeyError, TypeError, ValueError) as error:
        raise IntegrityError("invalid texture credits") from error
    notice = (
        "Celeste distribution\n"
        "Combined application: GPL-3.0-or-later. Original component terms remain in LICENSES/.\n"
        "Corresponding source accompanies this candidate; no publication is implied.\n"
        "Dataset sources and terms are recorded in LICENSES/skychart/data/PROVENANCE.json.\n\n"
        + original
        + "\n\n"
        + IJG_CREDIT
        + "\n\nExact planetary texture credits\n"
        + "\n".join(credits)
        + "\n"
    )
    payload["NOTICES.txt"] = notice.encode()
    payload["CHANGES.md"] = _read(sources, sky / "CHANGES.md")
    return payload


def check(sources: Path, candidate: Path) -> dict[str, Any]:
    expected = collect(sources)
    for name, content in expected.items():
        target = candidate / name
        if _read(candidate, target) != content:
            raise IntegrityError("installed legal asset differs from retained source: " + name)
    actual = {
        p.relative_to(candidate).as_posix()
        for p in (candidate / "LICENSES").rglob("*")
        if p.is_file()
    }
    if actual != {name for name in expected if name.startswith("LICENSES/")}:
        raise IntegrityError("installed legal asset inventory differs")
    return {
        "result": "pass",
        "license_files": len(actual),
        "texture_credits": 34,
        "sha256": {
            name: hashlib.sha256(content).hexdigest() for name, content in sorted(expected.items())
        },
    }


def install(sources: Path, candidate: Path) -> dict[str, Any]:
    for name, content in collect(sources).items():
        target = candidate / name
        target.parent.mkdir(parents=True, exist_ok=True)
        if target.exists() and target.read_bytes() != content:
            raise IntegrityError("conflicting legal asset: " + name)
        target.write_bytes(content)
    return check(sources, candidate)


def full_notices(payload: dict[str, bytes]) -> str:
    parts = [payload["NOTICES.txt"].decode("utf-8")]
    for name, content in sorted(payload.items()):
        if name.startswith("LICENSES/") and not name.endswith(".json"):
            parts.extend(
                ["\n" + "=" * 78, name, "=" * 78, content.decode("utf-8", errors="replace")]
            )
    return "\n".join(parts) + "\n"


def write_archive(payload: dict[str, bytes], destination: Path) -> Path:
    destination.parent.mkdir(parents=True, exist_ok=True)
    with (
        destination.open("wb") as stream,
        gzip.GzipFile(fileobj=stream, mode="wb", filename="", mtime=0) as compressed,
        tarfile.open(fileobj=compressed, mode="w", format=tarfile.PAX_FORMAT) as archive,
    ):
        for name, content in sorted(payload.items()):
            info = tarfile.TarInfo(name)
            info.size = len(content)
            info.mode = 0o644
            archive.addfile(info, io.BytesIO(content))
    with tarfile.open(destination) as archive:
        if set(archive.getnames()) != set(payload):
            raise IntegrityError("legal archive inventory mismatch")
        for item in archive.getmembers():
            member = archive.extractfile(item)
            if not item.isfile() or member is None or member.read() != payload[item.name]:
                raise IntegrityError("legal archive member differs")
    return destination
