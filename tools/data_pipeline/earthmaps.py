# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Offline, checksum-verified NASA Blue Marble resampling for the Earth textures."""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import re
import tempfile
from pathlib import Path
from typing import Any

from PIL import Image, __version__

OUTPUTS = {"tools/data/earthmap/earthmap1k.jpg": 1024, "tools/data/earthmap/earthmap4k.jpg": 4096}
SHA256 = re.compile(r"[0-9a-f]{64}")


def render(raw: bytes, source_sha256: str, widths: dict[str, int]) -> dict[str, bytes]:
    if (
        len(raw) > 32 * 1024 * 1024
        or not SHA256.fullmatch(source_sha256)
        or hashlib.sha256(raw).hexdigest() != source_sha256
    ):
        raise ValueError("source image checksum/size differs")
    if not widths or any(type(w) is not int or w <= 0 or w % 2 for w in widths.values()):
        raise ValueError("invalid Earth texture widths")
    try:
        with Image.open(io.BytesIO(raw)) as source:
            if (
                source.format != "JPEG"
                or source.mode != "RGB"
                or source.width != 2 * source.height
                or source.width * source.height > 64_000_000
                or source.width < max(widths.values())
            ):
                raise ValueError("source must be a sufficiently large RGB global 2:1 JPEG")
            source.load()
            outputs = {}
            for name, width in widths.items():
                resized = source.resize((width, width // 2), resample=Image.Resampling.LANCZOS)
                output = io.BytesIO()
                resized.save(
                    output,
                    format="JPEG",
                    quality=95,
                    subsampling=0,
                    optimize=False,
                    progressive=False,
                    exif=b"",
                )
                outputs[name] = output.getvalue()
            return outputs
    except (OSError, Image.DecompressionBombError) as error:
        raise ValueError("invalid source image") from error


def write_maps(root: Path, recipe: dict[str, Any], *, check: bool) -> int:
    rows = recipe.get("outputs")
    if not isinstance(rows, list) or len(rows) != 2:
        raise ValueError("both Earth texture outputs are required")
    seen: set[str] = set()
    for row in rows:
        if (
            not isinstance(row, dict)
            or row.get("path") not in OUTPUTS
            or row["path"] in seen
            or row.get("width") != OUTPUTS[row["path"]]
            or not isinstance(row.get("sha256"), str)
            or not SHA256.fullmatch(row["sha256"])
        ):
            raise ValueError("unparsed, duplicate or unsafe Earth output")
        seen.add(row["path"])
        target = root / row["path"]
        if target.is_symlink() or not target.resolve().is_relative_to(root.resolve()):
            raise ValueError("escaping Earth output")
    if recipe.get("schema_version") != 1 or recipe.get("pillow_version") != __version__:
        raise ValueError("unsupported recipe or unpinned Pillow version")
    source = recipe.get("source", {})
    name = source.get("path")
    if (
        not isinstance(name, str)
        or not name.startswith("data/sources/")
        or str(Path(name)) != name
        or ".." in Path(name).parts
        or "\\" in name
    ):
        raise ValueError("unsafe Earth source path")
    path = root / name
    if path.is_symlink() or not path.resolve().is_relative_to(root.resolve()):
        raise ValueError("escaping Earth source")
    if (
        not path.is_file()
        or path.stat().st_size != source.get("size")
        or path.stat().st_size > 32 * 1024 * 1024
    ):
        raise ValueError("missing or changed Earth source size")
    outputs = render(
        path.read_bytes(), source["sha256"], {row["path"]: row["width"] for row in rows}
    )
    for row in rows:
        if hashlib.sha256(outputs[row["path"]]).hexdigest() != row["sha256"]:
            raise ValueError("generated Earth texture hash differs from recipe")
    for row in rows:
        target = root / row["path"]
        data = outputs[row["path"]]
        if check:
            if not target.is_file() or target.read_bytes() != data:
                raise ValueError("committed Earth texture differs from its pipeline")
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.NamedTemporaryFile(
                dir=target.parent, suffix=".partial", delete=False
            ) as output:
                partial = Path(output.name)
                output.write(data)
            try:
                partial.chmod(0o644)
                partial.replace(target)
            finally:
                partial.unlink(missing_ok=True)
    return len(rows)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument(
        "--write", action="store_true", help="regenerate committed data; default checks it"
    )
    args = parser.parse_args()
    try:
        count = write_maps(
            args.root,
            json.loads((args.root / "data/images/earth.json").read_text()),
            check=not args.write,
        )
    except (OSError, ValueError, KeyError, TypeError) as error:
        print("FAILED: Earth texture pipeline: " + str(error))
        return 1
    print(f"PASS: {count} NASA Earth textures exactly match the pinned offline pipeline")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
