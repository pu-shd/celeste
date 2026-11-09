"""Explicit positive native command/evidence fixtures; no fetched program is executed."""

from __future__ import annotations

import hashlib
import io
import json
import tarfile
from pathlib import Path

NATIVE_NAMES = {
    "libcrypto.3.dylib",
    "libssl.3.dylib",
    "libjpeg.9.dylib",
    "libpng16.16.dylib",
    "xplanet",
}


def linked(path: str) -> str:
    name = Path(path).name
    assert name in NATIVE_NAMES
    names = (["@rpath/" + name] if name.endswith(".dylib") else []) + ["/usr/lib/libSystem.B.dylib"]
    if name == "libssl.3.dylib":
        names.append("@rpath/libcrypto.3.dylib")
    if name == "libpng16.16.dylib":
        names.append("/usr/lib/libz.1.dylib")
    if name == "xplanet":
        names.extend(["@rpath/libjpeg.9.dylib", "@rpath/libpng16.16.dylib"])
    return (
        path
        + ":\n"
        + "".join(
            " " + n + " (compatibility version 1.0.0, current version 1.0.0)\n" for n in names
        )
    )


def preview(name: str) -> bytes:
    assert name in {"earth.png", "earth.jpg", "moon.png"}
    return b"\x89PNG\r\n\x1a\nfixture" if name.endswith("png") else b"\xff\xd8fixture"


def render(name: str) -> dict[str, str | int]:
    return {
        "image": name,
        "width": 128,
        "height": 128,
        "colours": 16384,
        "sha256": hashlib.sha256(preview(name)).hexdigest(),
    }


def render_output(argv: list[str]) -> tuple[int, str, str]:
    name = Path(argv[-1]).name
    if name not in {"earth.png", "earth.jpg", "moon.png"}:
        return 0, "", ""
    return 0, "NATIVE_RENDER " + json.dumps(render(name)) + "\n", ""


def add_render_evidence(target: tarfile.TarFile) -> None:
    from tests.test_native_images import bmp

    for name in ("earth.png", "earth.jpg", "moon.png"):
        for filename, data in ((name, preview(name)), (name.replace(".", "-") + ".bmp", bmp())):
            member = tarfile.TarInfo("native-tests/" + filename)
            member.size = len(data)
            target.addfile(member, io.BytesIO(data))
    data = json.dumps(
        {"result": "pass", "renders": [render(n) for n in ("earth.png", "earth.jpg", "moon.png")]}
    ).encode()
    member = tarfile.TarInfo("native-tests/report.json")
    member.size = len(data)
    target.addfile(member, io.BytesIO(data))
