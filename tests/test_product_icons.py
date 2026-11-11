from __future__ import annotations

import hashlib
import io
import json
import plistlib
import struct
import tarfile
import zlib
from pathlib import Path
from typing import Any

import pytest

from cartes import branding, icons
from cartes.errors import IntegrityError
from tests.branding_fixtures import upstream_distribution, write_source


def test_product_candidate_cannot_pass_structural_checks_without_approved_icons(
    tmp_path: Path,
) -> None:
    from cartes import nativetest
    from tests.fakes import FakeRunner

    source = write_source(tmp_path / "source")
    unit = source / "skychart/cu_branding.pas"
    unit.write_text(
        unit.read_text().replace(
            "const\n",
            "const\n"
            " ProductVersion = '1.0.0-rc.6';\n ProductShortVersion = '1.0.0';\n"
            " ProductBundleVersion = '1.0.0fc6';\n ProductUpstreamVersion = '4.3-5056';\n",
        )
    )
    identity = branding.load(source)
    dist = upstream_distribution(tmp_path)
    branding.apply_to_distribution(dist, identity)
    checks = {
        c.name: c.result for c in nativetest.structural_checks(FakeRunner(), dist, [], "arm64")
    }
    assert checks.get("product.icons") == "fail"


def chunk(kind: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def filtered_png(filter_type: int) -> tuple[bytes, bytes]:
    width = 3
    pixels = bytes([10, 20, 30, 255, 40, 50, 60, 255, 70, 80, 90, 255] * 3)
    rows = []
    stride = width * 4
    for y in range(width):
        row = pixels[y * stride : (y + 1) * stride]
        previous = pixels[(y - 1) * stride : y * stride] if y else bytes(stride)
        encoded = []
        for x, value in enumerate(row):
            a, b, c = (row[x - 4] if x >= 4 else 0), previous[x], (previous[x - 4] if x >= 4 else 0)
            p = a + b - c
            distances = [abs(p - a), abs(p - b), abs(p - c)]
            paeth = (a, b, c)[distances.index(min(distances))]
            prediction = (0, a, b, (a + b) // 2, paeth)[filter_type]
            encoded.append((value - prediction) % 256)
        rows.append(bytes([filter_type]) + bytes(encoded))
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", width, width, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(b"".join(rows)))
        + chunk(b"IEND", b""),
        pixels,
    )


@pytest.mark.parametrize("filter_type", range(5))
def test_png_decoder_checks_actual_pixels_for_every_filter(filter_type: int) -> None:
    png, pixels = filtered_png(filter_type)
    assert icons.decode_png(png, 3) == pixels
    assert icons.decode_png(icons.encode_png(3, pixels), 3) == pixels


@pytest.mark.parametrize("mutation", ["crc", "truncated", "dimensions", "animated", "overflow"])
def test_invalid_png_is_rejected(mutation: str) -> None:
    raw, _ = filtered_png(0)
    if mutation == "crc":
        raw = raw[:-1] + bytes([raw[-1] ^ 1])
    elif mutation == "truncated":
        raw = raw[:-5]
    elif mutation == "dimensions":
        with pytest.raises(IntegrityError):
            icons.decode_png(raw, 16)
        return
    elif mutation == "animated":
        raw = raw[:33] + chunk(b"acTL", struct.pack(">II", 2, 0)) + raw[33:]
    else:
        raw = raw[:33] + chunk(b"IDAT", zlib.compress(b"\0" * 10000)) + chunk(b"IEND", b"")
    with pytest.raises(IntegrityError):
        icons.decode_png(raw, 3)


@pytest.fixture(scope="module")
def images() -> dict[str, bytes]:
    result = {}
    for kind, (_name, size) in icons.SLOTS.items():
        row = b"".join(bytes((20 + x % 40, 40, 60, 255)) for x in range(size))
        result[kind] = icons.encode_png(size, row * size)
    return result


def test_complete_icon_set_has_every_standard_and_retina_size(images: dict[str, bytes]) -> None:
    raw = icons.pack_icns(images)
    summary = icons.inspect_icns(raw)
    assert summary["representations"] == 10
    assert set(summary["pixels"]) == set(icons.SLOTS)
    assert summary["opaque_pixels"] > 1024 * 1024
    assert icons.pack_icns(images) == raw


def test_small_standard_icons_use_native_argb_resources(images: dict[str, bytes]) -> None:
    raw = icons.pack_icns(images)
    chunks = {}
    cursor = 8
    while cursor < len(raw):
        kind, length = struct.unpack_from(">4sI", raw, cursor)
        chunks[kind] = raw[cursor + 8 : cursor + length]
        cursor += length
    assert b"ic04" in chunks and b"ic05" in chunks
    assert chunks[b"ic04"].startswith(b"ARGB") and chunks[b"ic05"].startswith(b"ARGB")


@pytest.mark.parametrize(
    "mutation", ["missing", "duplicate", "transparent", "wrong_size", "length"]
)
def test_icon_payload_failures_are_closed(images: dict[str, bytes], mutation: str) -> None:
    modified = dict(images)
    if mutation == "missing":
        del modified["ic10"]
        with pytest.raises(IntegrityError):
            icons.pack_icns(modified)
        return
    if mutation == "transparent":
        modified["ic10"] = icons.encode_png(1024, bytes((20, 40, 60, 0)) * (1024 * 1024))
    elif mutation == "wrong_size":
        modified["ic10"] = images["ic09"]
    raw = icons.pack_icns(images)[8:]
    original = b"ic10" + struct.pack(">I", len(images["ic10"]) + 8) + images["ic10"]
    if mutation in {"transparent", "wrong_size"}:
        replacement = b"ic10" + struct.pack(">I", len(modified["ic10"]) + 8) + modified["ic10"]
        assert raw.count(original) == 1
        raw = raw.replace(original, replacement)
    if mutation == "duplicate":
        raw += b"ic10" + struct.pack(">I", len(images["ic10"]) + 8) + images["ic10"]
    raw = b"icns" + struct.pack(">I", len(raw) + 8) + raw
    if mutation == "length":
        raw += b"extra"
    with pytest.raises(IntegrityError):
        icons.inspect_icns(raw)


def test_native_argb_literal_and_repeat_streams_decode_without_losing_pixels() -> None:
    pixels = bytes((20, 40, 60, 255)) * 256
    repeated = b"ARGB" + b"".join(bytes((255, value, 251, value)) for value in (255, 20, 40, 60))
    assert icons._argb_pixels(repeated, 16) == pixels
    literal = icons._argb_payload(pixels)
    assert literal == repeated
    assert len(literal) < len(pixels), "native ICNS must use the compact compressed ARGB form"
    assert icons._argb_pixels(literal, 16) == pixels
    for invalid in (repeated[:-1], repeated + b"extra", b"ARGB" + bytes((255, 1)) * 8):
        with pytest.raises(IntegrityError):
            icons._argb_pixels(invalid, 16)


@pytest.mark.parametrize("key", ["ic04", "ic05"])
def test_native_encoder_reference_rejects_any_changed_small_icon_pixel(
    images: dict[str, bytes], key: str
) -> None:
    icons.validate_native_encoding(images, icons.pack_icns(images))
    changed = dict(images)
    size = icons.SLOTS[key][1]
    pixels = bytearray(icons.decode_png(images[key], size))
    pixels[-2] ^= 1
    changed[key] = icons.encode_png(size, bytes(pixels))
    with pytest.raises(IntegrityError, match="native encoder"):
        icons.validate_native_encoding(images, icons.pack_icns(changed))


def test_native_reference_metadata_cannot_overrun_its_container(images: dict[str, bytes]) -> None:
    metadata = plistlib.dumps(
        {"$archiver": "NSKeyedArchiver", "$version": 100000, "$objects": []},
        fmt=plistlib.FMT_BINARY,
    )
    payload = (
        icons.pack_icns(images)[8:] + b"info" + struct.pack(">I", len(metadata) + 9) + metadata
    )
    raw = b"icns" + struct.pack(">I", len(payload) + 8) + payload
    with pytest.raises(IntegrityError):
        icons.validate_native_encoding(images, raw)


def snapshot(repo_root: Path, path: Path, *, alter_source: bool = False) -> Path:
    with tarfile.open(path, "w:gz") as archive:
        for name in (
            "config/product-icons.json",
            "src/cartes/icons.py",
            *(f"assets/icon-drafts/{role}.svg" for role in ("main", "varobs", "catgen")),
        ):
            data = (repo_root / name).read_bytes()
            if alter_source and name.endswith("main.svg"):
                data += b"\nchanged after owner approval"
            member = tarfile.TarInfo("packaging/" + name)
            member.size = len(data)
            archive.addfile(member, io.BytesIO(data))
    return path


def test_snapshot_contains_exact_approved_preferred_sources(
    repo_root: Path, tmp_path: Path
) -> None:
    recipe, sources = icons.snapshot_sources(snapshot(repo_root, tmp_path / "good.tar.gz"))
    assert set(sources) == {"main", "varobs", "catgen"}
    assert all(
        hashlib.sha256(sources[k]).hexdigest() == recipe["files"][k]["sha256"] for k in sources
    )
    with pytest.raises(IntegrityError, match="approved"):
        icons.snapshot_sources(snapshot(repo_root, tmp_path / "changed.tar.gz", alter_source=True))


def test_opaque_white_padding_fails_background_contract() -> None:
    with pytest.raises(IntegrityError, match="background"):
        icons.check_master(bytes((255, 255, 255, 255)) * 1024 * 1024, ["#16395d", "#06101e"])


@pytest.mark.parametrize("mutation", ["png", "plist", "source", "manifest", "schema", "missing"])
def test_installed_bundle_icons_are_bound_to_sources_and_plists(
    repo_root: Path,
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
    images: dict[str, bytes],
    mutation: str,
) -> None:
    identity = branding.load(write_source(tmp_path / "source"))
    dist = upstream_distribution(tmp_path)
    branding.apply_to_distribution(dist, identity)
    raw = icons.pack_icns(images)

    def export(_runner: Any, recipe: Any, _sources: Any, output: Path) -> dict[str, Path]:
        output.mkdir(parents=True)
        result = {}
        for role in ("main", "varobs", "catgen"):
            path = output / (role + ".icns")
            colored = {}
            start, end = (bytes.fromhex(c[1:]) for c in recipe["files"][role]["background"])
            middle = bytes((a + b) // 2 for a, b in zip(start, end, strict=True))
            for key, (_name, size) in icons.SLOTS.items():
                pixels = bytearray(icons.decode_png(images[key], size))
                for offset, color in (
                    (0, start),
                    ((size - 1) * 4, middle),
                    ((size - 1) * size * 4, middle),
                    ((size * size - 1) * 4, end),
                ):
                    pixels[offset : offset + 3] = color
                colored[key] = icons.encode_png(size, bytes(pixels))
            path.write_bytes(icons.pack_icns(colored))
            result[role] = path
        return result

    monkeypatch.setattr(icons, "export_icons", export)
    from tests.fakes import FakeRunner

    summary = icons.install(
        FakeRunner(),
        snapshot(repo_root, tmp_path / "pkg.tar.gz"),
        dist,
        identity,
        tmp_path / "export",
    )
    assert summary["result"] == "pass" and len(summary["icons"]) == 3
    assert icons.validate_distribution(dist)["result"] == "pass"
    for app in identity.applications:
        info = plistlib.loads((dist / app.bundle_name / "Contents/Info.plist").read_bytes())
        assert info["CFBundleIconFile"] == "AppIcon"
    icon = dist / identity.applications[0].bundle_name / "Contents/Resources/AppIcon.icns"
    if mutation == "png":
        icon.write_bytes(raw[:-1])
    elif mutation == "plist":
        path = icon.parent.parent / "Info.plist"
        info = plistlib.loads(path.read_bytes())
        info["CFBundleIconFile"] = "old-upstream-icon"
        path.write_bytes(plistlib.dumps(info))
    elif mutation == "source":
        (dist / "branding/icons/main.svg").write_bytes(b"altered")
    elif mutation in {"manifest", "schema"}:
        doc = json.loads((dist / icons.MANIFEST).read_text())
        if mutation == "manifest":
            doc["icons"]["main"]["sha256"] = "0" * 64
        else:
            doc["schema_version"] = True
        (dist / icons.MANIFEST).write_text(json.dumps(doc))
    else:
        icon.unlink()
    with pytest.raises(IntegrityError):
        icons.validate_distribution(dist)
