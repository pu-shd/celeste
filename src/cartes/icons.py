"""Export approved, full-canvas artwork and bind it to every product bundle."""

from __future__ import annotations

import hashlib
import json
import plistlib
import re
import struct
import sys
import tarfile
import tempfile
import zlib
from pathlib import Path
from typing import Any

from cartes import branding
from cartes.errors import IntegrityError
from cartes.fsutil import atomic_write_json, sha256_file
from cartes.runner import Runner

MANIFEST = "PRODUCT-ICONS.json"
NOTICE = (
    "NavCeleste main, VarObs and CatGen application icons\n"
    "Copyright 2026 NavCeleste contributors\n"
    "SPDX-License-Identifier: GPL-3.0-or-later\n"
    "Original editable SVG preferred sources are beside this notice.\n"
    "The exact export recipe and approval are recorded in recipe.json.\n"
    "The full license is in LICENSES/skychart/GPL-3.0-or-later.txt at the distribution root.\n"
)
ROLES = {"main", "varobs", "catgen"}
SLOTS = {
    "ic04": ("icon_16x16.png", 16),
    "ic11": ("icon_16x16@2x.png", 32),
    "ic05": ("icon_32x32.png", 32),
    "ic12": ("icon_32x32@2x.png", 64),
    "ic07": ("icon_128x128.png", 128),
    "ic13": ("icon_128x128@2x.png", 256),
    "ic08": ("icon_256x256.png", 256),
    "ic14": ("icon_256x256@2x.png", 512),
    "ic09": ("icon_512x512.png", 512),
    "ic10": ("icon_512x512@2x.png", 1024),
}
PNG = b"\x89PNG\r\n\x1a\n"


def _chunk(kind: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def encode_png(size: int, pixels: bytes) -> bytes:
    if not 1 <= size <= 1024 or len(pixels) != size * size * 4:
        raise IntegrityError("invalid icon pixel dimensions")
    stride = size * 4
    rows = b"".join(b"\0" + pixels[y : y + stride] for y in range(0, len(pixels), stride))
    return (
        PNG
        + _chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
        + _chunk(b"sRGB", b"\0")
        + _chunk(b"IDAT", zlib.compress(rows, 9))
        + _chunk(b"IEND", b"")
    )


def decode_png(raw: bytes, size: int) -> bytes:
    """Decode bounded 8-bit RGB/RGBA PNGs, checking CRCs and all scanline filters."""
    if not 1 <= size <= 1024 or len(raw) > 8_000_000 or not raw.startswith(PNG):
        raise IntegrityError("invalid icon PNG")
    cursor, channels = 8, 0
    compressed = bytearray()
    ended = False
    allowed = {
        b"IHDR",
        b"IDAT",
        b"IEND",
        b"sRGB",
        b"iCCP",
        b"cHRM",
        b"gAMA",
        b"pHYs",
        b"eXIf",
        b"tEXt",
        b"iTXt",
        b"zTXt",
        b"bKGD",
        b"sBIT",
    }
    while cursor < len(raw):
        if cursor + 12 > len(raw):
            raise IntegrityError("truncated icon PNG")
        length, kind = struct.unpack_from(">I4s", raw, cursor)
        end = cursor + 12 + length
        if end > len(raw) or kind not in allowed:
            raise IntegrityError("unsupported or incomplete icon PNG chunk")
        data = raw[cursor + 8 : end - 4]
        crc = struct.unpack_from(">I", raw, end - 4)[0]
        if zlib.crc32(kind + data) != crc:
            raise IntegrityError("icon PNG CRC mismatch")
        if kind == b"IHDR":
            if cursor != 8 or channels or length != 13:
                raise IntegrityError("invalid icon PNG header")
            width, height, bits, color, compression, filtering, interlace = struct.unpack(
                ">IIBBBBB", data
            )
            if (width, height, bits, compression, filtering, interlace) != (
                size,
                size,
                8,
                0,
                0,
                0,
            ) or color not in (2, 6):
                raise IntegrityError("unsupported icon PNG dimensions or format")
            channels = 4 if color == 6 else 3
        elif not channels:
            raise IntegrityError("missing icon PNG header")
        elif kind == b"IDAT":
            compressed.extend(data)
        elif kind == b"IEND":
            if length or end != len(raw):
                raise IntegrityError("invalid icon PNG ending")
            ended = True
        cursor = end
    if not ended or not compressed:
        raise IntegrityError("missing icon PNG image data")
    expected = size * (1 + size * channels)
    try:
        decoder = zlib.decompressobj()
        scanlines = decoder.decompress(bytes(compressed), expected + 1)
        if len(scanlines) != expected or not decoder.eof or decoder.unused_data:
            raise IntegrityError("invalid icon PNG decompressed length")
    except zlib.error as error:
        raise IntegrityError("invalid compressed icon PNG") from error
    stride = size * channels
    previous = bytearray(stride)
    output = bytearray()
    for y in range(size):
        start = y * (stride + 1)
        filtering = scanlines[start]
        row = bytearray(scanlines[start + 1 : start + 1 + stride])
        if filtering > 4:
            raise IntegrityError("invalid icon PNG filter")
        if filtering:
            for x in range(stride):
                a = row[x - channels] if x >= channels else 0
                b = previous[x]
                c = previous[x - channels] if x >= channels else 0
                if filtering == 1:
                    value = a
                elif filtering == 2:
                    value = b
                elif filtering == 3:
                    value = (a + b) // 2
                else:
                    p = a + b - c
                    distances = (abs(p - a), abs(p - b), abs(p - c))
                    value = (a, b, c)[distances.index(min(distances))]
                row[x] = (row[x] + value) & 255
        if channels == 4:
            output.extend(row)
        else:
            for x in range(0, stride, 3):
                output.extend(row[x : x + 3])
                output.append(255)
        previous = row
    return bytes(output)


def check_master(pixels: bytes, background: list[str], size: int = 1024) -> None:
    if len(pixels) != size * size * 4 or pixels[3::4] != b"\xff" * size * size:
        raise IntegrityError("icon must fill its entire canvas without transparent padding")
    first, last = (tuple(bytes.fromhex(color[1:])) for color in background)
    middle = tuple((a + b) // 2 for a, b in zip(first, last, strict=True))
    for offset, expected in (
        (0, first),
        ((size - 1) * 4, middle),
        ((size - 1) * size * 4, middle),
        ((size * size - 1) * 4, last),
    ):
        if any(abs(a - b) > 6 for a, b in zip(pixels[offset : offset + 3], expected, strict=True)):
            raise IntegrityError("icon background differs from approved full-canvas gradient")


def _images(raw: bytes, *, native: bool = False) -> dict[str, bytes]:
    if len(raw) > 16_000_000 or raw[:4] != b"icns" or len(raw) < 8:
        raise IntegrityError("invalid ICNS container")
    if struct.unpack_from(">I", raw, 4)[0] != len(raw):
        raise IntegrityError("ICNS length mismatch")
    cursor = 8
    result = {}
    info_seen = False
    while cursor < len(raw):
        if cursor + 8 > len(raw):
            raise IntegrityError("truncated ICNS representation")
        kind, length = struct.unpack_from(">4sI", raw, cursor)
        if length < 8 or cursor + length > len(raw):
            raise IntegrityError("ICNS representation exceeds its container")
        key = kind.decode("ascii", errors="replace")
        if key == "info" and native and not info_seen and 8 < length <= 4104:
            payload = raw[cursor + 8 : cursor + length]
            try:
                info = plistlib.loads(payload)
                if (
                    not payload.startswith(b"bplist00")
                    or not isinstance(info, dict)
                    or info.get("$archiver") != "NSKeyedArchiver"
                    or info.get("$version") != 100000
                    or not isinstance(info.get("$objects"), list)
                ):
                    raise ValueError("unexpected native icon metadata")
            except (ValueError, plistlib.InvalidFileException) as error:
                raise IntegrityError("invalid native ICNS metadata") from error
            info_seen = True
            cursor += length
            continue
        if key not in SLOTS or key in result or length < 8 or cursor + length > len(raw):
            raise IntegrityError("unknown, duplicate or invalid ICNS representation")
        payload = raw[cursor + 8 : cursor + length]
        result[key] = (
            encode_png(SLOTS[key][1], _argb_pixels(payload, SLOTS[key][1]))
            if key in {"ic04", "ic05"}
            else payload
        )
        cursor += length
    if set(result) != set(SLOTS):
        raise IntegrityError("ICNS lacks a required standard or Retina representation")
    return result


def validate_native_encoding(images: dict[str, bytes], raw: bytes) -> None:
    reference = _images(raw, native=True)
    for key, (_name, size) in SLOTS.items():
        if decode_png(images[key], size) != decode_png(reference[key], size):
            raise IntegrityError("native encoder changed icon pixels: " + key)


def inspect_icns(raw: bytes) -> dict[str, Any]:
    images = _images(raw)
    hashes = {}
    count = 0
    for key, (_name, size) in SLOTS.items():
        pixels = decode_png(images[key], size)
        if pixels[3::4] != b"\xff" * size * size:
            raise IntegrityError("transparent padding in ICNS")
        if len(set(zip(pixels[0::4], pixels[1::4], pixels[2::4], strict=True))) < 8:
            raise IntegrityError("blank icon representation")
        hashes[key] = hashlib.sha256(pixels).hexdigest()
        count += size * size
    return {"representations": len(images), "opaque_pixels": count, "pixels": hashes}


def pack_icns(images: dict[str, bytes]) -> bytes:
    if set(images) != set(SLOTS):
        raise IntegrityError("incomplete icon set")
    chunks = []
    for key, (_name, size) in SLOTS.items():
        data = (
            _argb_payload(decode_png(images[key], size)) if key in {"ic04", "ic05"} else images[key]
        )
        chunks.append(key.encode() + struct.pack(">I", len(data) + 8) + data)
    payload = b"".join(chunks)
    raw = b"icns" + struct.pack(">I", len(payload) + 8) + payload
    inspect_icns(raw)
    return raw


def _argb_payload(pixels: bytes) -> bytes:
    # Canonical greedy planar ARGB RLE. Compressing the opaque alpha plane keeps
    # the payload smaller than raw ARGB, as required by native Icon Services.
    chunks = [b"ARGB"]
    for channel in (pixels[3::4], pixels[0::4], pixels[1::4], pixels[2::4]):
        cursor = 0
        while cursor < len(channel):
            run = 1
            while (
                run < 130
                and cursor + run < len(channel)
                and channel[cursor + run] == channel[cursor]
            ):
                run += 1
            if run >= 3:
                chunks.append(bytes((run + 125, channel[cursor])))
                cursor += run
            else:
                start = cursor
                cursor += 1
                while cursor - start < 128 and cursor < len(channel):
                    if (
                        cursor + 2 < len(channel)
                        and channel[cursor] == channel[cursor + 1] == channel[cursor + 2]
                    ):
                        break
                    cursor += 1
                block = channel[start:cursor]
                chunks.extend((bytes([len(block) - 1]), block))
    return b"".join(chunks)


def _argb_pixels(raw: bytes, size: int) -> bytes:
    if not raw.startswith(b"ARGB") or size not in (16, 32):
        raise IntegrityError("invalid native ARGB icon")
    cursor = 4
    planes = []
    count = size * size
    for _ in range(4):
        plane = bytearray()
        while len(plane) < count:
            if cursor >= len(raw):
                raise IntegrityError("truncated native ARGB icon")
            control = raw[cursor]
            cursor += 1
            length = control - 125 if control >= 128 else control + 1
            if len(plane) + length > count:
                raise IntegrityError("native ARGB icon exceeds its pixel dimensions")
            if control >= 128:
                if cursor >= len(raw):
                    raise IntegrityError("truncated native ARGB run")
                plane.extend(bytes([raw[cursor]]) * length)
                cursor += 1
            else:
                if cursor + length > len(raw):
                    raise IntegrityError("truncated native ARGB literal")
                plane.extend(raw[cursor : cursor + length])
                cursor += length
        planes.append(plane)
    if cursor != len(raw):
        raise IntegrityError("extra native ARGB icon data")
    alpha, red, green, blue = planes
    return bytes(value for pixel in zip(red, green, blue, alpha, strict=True) for value in pixel)


def _recipe(raw: bytes) -> dict[str, Any]:
    try:
        doc = json.loads(raw)
        if (
            not isinstance(doc, dict)
            or set(doc) != {"schema_version", "license", "copyright", "approval", "files"}
            or type(doc["schema_version"]) is not int
            or doc["schema_version"] != 1
            or doc["license"] != "GPL-3.0-or-later"
            or doc["copyright"] != "2026 NavCeleste contributors"
            or not re.fullmatch(
                r"https://github\.com/pu-shd/cartes/issues/40#issuecomment-[0-9]+", doc["approval"]
            )
            or not isinstance(doc["files"], dict)
            or set(doc["files"]) != ROLES
        ):
            raise ValueError("invalid icon recipe")
        for role, record in doc["files"].items():
            if (
                not isinstance(record, dict)
                or set(record) != {"path", "sha256", "background"}
                or record["path"] != f"assets/icon-drafts/{role}.svg"
                or not re.fullmatch(r"[a-f0-9]{64}", record["sha256"])
                or not isinstance(record["background"], list)
                or len(record["background"]) != 2
                or any(not re.fullmatch(r"#[0-9a-f]{6}", c) for c in record["background"])
            ):
                raise ValueError("invalid icon source")
        return doc
    except (ValueError, KeyError, TypeError) as error:
        raise IntegrityError("invalid approved icon recipe") from error


def snapshot_sources(snapshot: Path) -> tuple[dict[str, Any], dict[str, bytes]]:
    """Read only approved assets from the manifest-bound packaging Git archive."""
    try:
        with tarfile.open(snapshot, "r:gz") as archive:
            members = archive.getmembers()
            prefixes = {Path(m.name).parts[0] for m in members}
            if len(prefixes) != 1 or any(
                Path(m.name).is_absolute() or ".." in Path(m.name).parts for m in members
            ):
                raise IntegrityError("unsafe packaging icon source archive")
            prefix = prefixes.pop()

            def read(name: str) -> bytes:
                matches = [m for m in members if m.name == prefix + "/" + name]
                if (
                    len(matches) != 1
                    or not matches[0].isfile()
                    or not 0 < matches[0].size <= 100000
                ):
                    raise IntegrityError("missing or unsafe preferred icon source: " + name)
                stream = archive.extractfile(matches[0])
                if stream is None:
                    raise IntegrityError("missing preferred icon source")
                return stream.read()

            recipe = _recipe(read("config/product-icons.json"))
            read("src/cartes/icons.py")
            sources = {role: read(record["path"]) for role, record in recipe["files"].items()}
            if any(
                hashlib.sha256(raw).hexdigest() != recipe["files"][role]["sha256"]
                for role, raw in sources.items()
            ):
                raise IntegrityError("icon source differs from owner-approved bytes")
            return recipe, sources
    except (OSError, tarfile.TarError, IndexError) as error:
        raise IntegrityError("invalid packaging icon source archive") from error


def export_icons(
    runner: Runner, recipe: dict[str, Any], sources: dict[str, bytes], output: Path
) -> dict[str, Path]:
    if runner.run(["/usr/bin/uname", "-m"]).stdout.strip() != "arm64":
        raise IntegrityError("native icon export requires Apple Silicon")
    macos = runner.run(["/usr/bin/sw_vers", "-productVersion"]).stdout.strip()
    if not re.fullmatch(r"[0-9]+\.[0-9]+(?:\.[0-9]+)?", macos):
        raise IntegrityError("unparsed native icon export environment")
    environment = {
        "architecture": "arm64",
        "macos": macos,
        "python": list(sys.version_info[:3]),
        "zlib": zlib.ZLIB_RUNTIME_VERSION,
        "tools": {
            name: sha256_file(Path("/usr/bin") / name) for name in ("qlmanage", "sips", "iconutil")
        },
        "srgb_profile_sha256": sha256_file(
            Path("/System/Library/ColorSync/Profiles/sRGB Profile.icc")
        ),
    }
    output.mkdir(parents=True, exist_ok=False)
    result = {}
    for role, source in sorted(sources.items()):
        renditions = []
        for attempt in range(2):
            with tempfile.TemporaryDirectory(prefix=role + "-", dir=output) as temporary:
                folder = Path(temporary)
                svg = folder / (role + ".svg")
                svg.write_bytes(source)
                runner.run(["/usr/bin/qlmanage", "-t", "-s", "1024", "-o", str(folder), str(svg)])
                original = folder / (role + ".svg.png")
                normalized = folder / "master.png"
                runner.run(
                    [
                        "/usr/bin/sips",
                        "--matchTo",
                        "/System/Library/ColorSync/Profiles/sRGB Profile.icc",
                        str(original),
                        "--out",
                        str(normalized),
                    ]
                )
                pixels = decode_png(normalized.read_bytes(), 1024)
                check_master(pixels, recipe["files"][role]["background"])
                normalized.write_bytes(encode_png(1024, pixels))
                if attempt == 0:
                    (output / (role + ".png")).write_bytes(normalized.read_bytes())
                images = {}
                for key, (name, size) in SLOTS.items():
                    target = folder / name
                    runner.run(
                        [
                            "/usr/bin/sips",
                            "-z",
                            str(size),
                            str(size),
                            str(normalized),
                            "--out",
                            str(target),
                        ]
                    )
                    pixels = decode_png(target.read_bytes(), size)
                    check_master(pixels, recipe["files"][role]["background"], size)
                    images[key] = encode_png(size, pixels)
                iconset = folder / "source.iconset"
                iconset.mkdir()
                for key, (name, _size) in SLOTS.items():
                    (iconset / name).write_bytes(images[key])
                reference = folder / "native-reference.icns"
                runner.run(["/usr/bin/iconutil", "-c", "icns", str(iconset), "-o", str(reference)])
                validate_native_encoding(images, reference.read_bytes())
                raw = pack_icns(images)
                icns = folder / "AppIcon.icns"
                icns.write_bytes(raw)
                decoded = folder / "native.iconset"
                runner.run(["/usr/bin/iconutil", "-c", "iconset", str(icns), "-o", str(decoded)])
                if {p.name for p in decoded.iterdir()} != {name for name, _size in SLOTS.values()}:
                    raise IntegrityError("native ICNS parser lost a required representation")
                for key, (name, size) in SLOTS.items():
                    native_pixels = decode_png((decoded / name).read_bytes(), size)
                    if native_pixels[3::4] != b"\xff" * size * size:
                        raise IntegrityError("native ICNS decoding introduced transparent padding")
                    # The current native decoder zeroes the last blue component
                    # of small ARGB entries, including Apple's own exports. All
                    # pixels in these two entries are checked against the native
                    # encoder above; larger PNG entries also round-trip exactly.
                    if key not in {"ic04", "ic05"} and native_pixels != decode_png(
                        images[key], size
                    ):
                        raise IntegrityError("native ICNS round-trip changed icon pixels: " + key)
                renditions.append(raw)
        if renditions[0] != renditions[1]:
            raise IntegrityError("native icon export is not reproducible")
        target = output / (role + ".icns")
        target.write_bytes(renditions[0])
        result[role] = target
    if set(result) != ROLES:
        raise IntegrityError("missing native icon export")
    atomic_write_json(
        output / "environment.json",
        {
            "result": "pass",
            **environment,
            "exports_per_icon": 2,
            "representations_per_icon": len(SLOTS),
            "identical_exports": sorted(result),
            "native_encoded_representations": 60,
            "native_decoded_png_representations": 48,
            "native_argb_geometry_representations": 12,
        },
    )
    return result


def install(
    runner: Runner, snapshot: Path, dist: Path, identity: branding.Identity, output: Path
) -> dict[str, Any]:
    if dist.is_symlink() or any(p.is_symlink() for p in dist.rglob("*")):
        raise IntegrityError("unsafe distribution for icon installation")
    recipe, sources = snapshot_sources(snapshot)
    generated = export_icons(runner, recipe, sources, output)
    preferred = dist / "branding/icons"
    preferred.mkdir(parents=True, exist_ok=False)
    recipe_raw = (json.dumps(recipe, indent=2) + "\n").encode()
    (preferred / "recipe.json").write_bytes(recipe_raw)
    (preferred / "NOTICE.txt").write_text(NOTICE)
    rows = {}
    for app in identity.applications:
        raw = generated[app.role].read_bytes()
        summary = inspect_icns(raw)
        contents = dist / app.bundle_name / "Contents"
        plist = contents / "Info.plist"
        info = plistlib.loads(plist.read_bytes())
        previous = info.get("CFBundleIconFile")
        if previous is not None:
            if not isinstance(previous, str) or not re.fullmatch(
                r"[A-Za-z0-9_-]+(?:\.icns)?", previous
            ):
                raise IntegrityError("unsafe previous bundle icon reference")
            old = (
                contents
                / "Resources"
                / (previous if previous.endswith(".icns") else previous + ".icns")
            )
            old.unlink(missing_ok=True)
        resources = contents / "Resources"
        resources.mkdir(exist_ok=True)
        icon = resources / "AppIcon.icns"
        icon.write_bytes(raw)
        info["CFBundleIconFile"] = "AppIcon"
        info.pop("CFBundleIconName", None)
        info.pop("CFBundleIcons", None)
        plist.write_bytes(plistlib.dumps(info))
        source = preferred / (app.role + ".svg")
        source.write_bytes(sources[app.role])
        rows[app.role] = {
            "bundle": app.bundle_name,
            "icon": icon.relative_to(dist).as_posix(),
            "sha256": sha256_file(icon),
            "source": source.relative_to(dist).as_posix(),
            "source_sha256": sha256_file(source),
            "pixels": summary["pixels"],
        }
    atomic_write_json(
        dist / MANIFEST,
        {
            "schema_version": 1,
            "license": recipe["license"],
            "copyright": recipe["copyright"],
            "approval": recipe["approval"],
            "recipe_sha256": hashlib.sha256(recipe_raw).hexdigest(),
            "icons": rows,
        },
    )
    return validate_distribution(dist)


def _regular(path: Path, limit: int) -> bytes:
    if path.is_symlink() or not path.is_file() or not 0 < path.stat().st_size <= limit:
        raise IntegrityError("missing or unsafe installed icon metadata")
    return path.read_bytes()


def validate_distribution(dist: Path) -> dict[str, Any]:
    if dist.is_symlink() or any(p.is_symlink() for p in dist.rglob("*")):
        raise IntegrityError("unsafe distribution for icon validation")
    identity = branding.read_distribution_identity(dist)
    try:
        doc = json.loads(_regular(dist / MANIFEST, 32768))
        raw = _regular(dist / "branding/icons/recipe.json", 32768)
        recipe = _recipe(raw)
        if _regular(dist / "branding/icons/NOTICE.txt", 8192).decode() != NOTICE:
            raise IntegrityError("missing or changed product icon notice")
        if (
            set(doc)
            != {"schema_version", "license", "copyright", "approval", "recipe_sha256", "icons"}
            or type(doc["schema_version"]) is not int
            or doc["schema_version"] != 1
            or set(doc["icons"]) != ROLES
            or doc["recipe_sha256"] != hashlib.sha256(raw).hexdigest()
            or any(doc[k] != recipe[k] for k in ("license", "copyright", "approval"))
        ):
            raise IntegrityError("invalid installed icon manifest")
        for app in identity.applications:
            row = doc["icons"][app.role]
            expected_icon = app.bundle_name + "/Contents/Resources/AppIcon.icns"
            expected_source = f"branding/icons/{app.role}.svg"
            if (
                set(row) != {"bundle", "icon", "sha256", "source", "source_sha256", "pixels"}
                or row["bundle"] != app.bundle_name
                or row["icon"] != expected_icon
                or row["source"] != expected_source
            ):
                raise IntegrityError("icon manifest differs from canonical bundle identity")
            source = _regular(dist / expected_source, 100000)
            if (
                hashlib.sha256(source).hexdigest() != row["source_sha256"]
                or row["source_sha256"] != recipe["files"][app.role]["sha256"]
            ):
                raise IntegrityError("installed icon preferred source differs from approval")
            icon = _regular(dist / expected_icon, 16000000)
            summary = inspect_icns(icon)
            if (
                hashlib.sha256(icon).hexdigest() != row["sha256"]
                or summary["pixels"] != row["pixels"]
            ):
                raise IntegrityError("installed icon differs from its pixel/hash manifest")
            for key, png in _images(icon).items():
                size = SLOTS[key][1]
                check_master(decode_png(png, size), recipe["files"][app.role]["background"], size)
            info = plistlib.loads(_regular(dist / app.bundle_name / "Contents/Info.plist", 1048576))
            if info.get("CFBundleIconFile") != "AppIcon" or any(
                k in info for k in ("CFBundleIconName", "CFBundleIcons")
            ):
                raise IntegrityError("bundle plist does not select the approved icon")
        return {"result": "pass", **doc}
    except (ValueError, KeyError, TypeError, OSError) as error:
        raise IntegrityError("invalid installed product icons") from error


def provenance(dist: Path) -> dict[str, dict[str, str]]:
    doc = validate_distribution(dist)
    names = [MANIFEST, "branding/icons/recipe.json", "branding/icons/NOTICE.txt"]
    for row in doc["icons"].values():
        names.extend((row["icon"], row["source"]))
    return {
        name: {
            "path": name,
            "sha256": sha256_file(dist / name),
            "review": "approved",
            "license": doc["license"],
            "copyright": doc["copyright"],
        }
        for name in names
    }
