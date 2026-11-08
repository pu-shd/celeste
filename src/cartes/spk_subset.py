# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Pinned numeric SPK type-2 subsets, authored from the public NAIF file format.

No SPICE implementation code is used. Selected coefficient records are retained
byte for byte. Modified-kernel
attribution, descriptors and directories explicitly describe the subset.
The public materializer always checks every input part and the complete output.
"""

from __future__ import annotations

import hashlib
import math
import os
import re
import struct
import tempfile
from collections.abc import Callable
from pathlib import Path
from typing import Any, Protocol
from urllib.parse import urlsplit

BLOCK = 1024
DAY = 86400.0
J2000 = 2451545.0
MAX_PREFIX = 1 << 20
MAX_PART = 1 << 29
MAX_OUTPUT = 1 << 30
DIGEST = re.compile(r"[0-9a-f]{64}")


class _Output(Protocol):
    def write(self, data: bytes, /) -> int: ...
    def flush(self) -> None: ...
    def tell(self) -> int: ...


class SpkError(ValueError):
    """Unsupported or incomplete scientific data must fail closed."""


def _require(ok: bool, message: str) -> None:
    if not ok:
        raise SpkError(message)


def _int(value: Any, name: str, minimum: int = 0) -> int:
    _require(isinstance(value, int) and not isinstance(value, bool), f"{name}: integer required")
    _require(value >= minimum, f"{name}: invalid lower bound")
    return int(value)


def _real(value: Any, name: str) -> float:
    _require(
        isinstance(value, (int, float)) and not isinstance(value, bool), f"{name}: number required"
    )
    number = float(value)
    _require(math.isfinite(number), f"{name}: finite number required")
    return number


def _sha(value: Any) -> str:
    _require(isinstance(value, str) and DIGEST.fullmatch(value) is not None, "SHA-256 required")
    return str(value)


def _url(value: Any) -> str:
    _require(isinstance(value, str), "public HTTPS URL required")
    try:
        url = urlsplit(value)
    except ValueError as exc:
        raise SpkError("public HTTPS URL required") from exc
    _require(
        url.scheme == "https"
        and bool(url.hostname)
        and url.username is None
        and url.password is None
        and not url.fragment,
        "public HTTPS URL required",
    )
    return str(value)


def _part(offset: int, data: bytes) -> dict[str, Any]:
    return {"offset": offset, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}


def _part_spec(part: Any, total: int) -> dict[str, Any]:
    _require(
        isinstance(part, dict) and set(part) == {"offset", "size", "sha256"}, "invalid range spec"
    )
    offset = _int(part["offset"], "range offset")
    size = _int(part["size"], "range size", 1)
    _require(size <= MAX_PART and offset + size <= total, "range exceeds source bounds")
    _sha(part["sha256"])
    return dict(part)


def _row_key(row: dict[str, Any]) -> tuple[Any, ...]:
    return tuple(
        row[key]
        for key in (
            "target",
            "center",
            "frame",
            "type",
            "start_et",
            "stop_et",
            "first_word",
            "last_word",
        )
    )


def _prefix_index(
    prefix: bytes, source_size: int, get_index: Callable[[int], bytes]
) -> tuple[int, list[dict[str, Any]]]:
    _require(len(prefix) >= BLOCK and prefix[:8] == b"DAF/SPK ", "SPK file record missing")
    _require(prefix[88:96] == b"LTL-IEEE", "only little-endian IEEE SPK is supported")
    _require(struct.unpack_from("<ii", prefix, 8) == (2, 6), "unsupported DAF dimensions")
    forward, backward = struct.unpack_from("<ii", prefix, 76)
    _require(forward >= 3 and backward >= forward, "invalid summary endpoints")
    size = (forward + 1) * BLOCK
    _require(size <= MAX_PREFIX and len(prefix) == size, "invalid SPK prefix length")
    rows: list[dict[str, Any]] = []
    seen: set[int] = set()
    previous_record = 0
    record = forward
    while record:
        _require(record not in seen and len(seen) < 128, "cyclic or excessive summary chain")
        _require(
            record >= forward and (record + 1) * BLOCK <= source_size, "summary outside source"
        )
        seen.add(record)
        block = prefix[(forward - 1) * BLOCK :] if record == forward else get_index(record)
        _require(len(block) == 2 * BLOCK, "incomplete index/name record pair")
        following, previous, count = struct.unpack_from("<ddd", block)
        _require(
            all(math.isfinite(v) and v.is_integer() for v in (following, previous, count)),
            "invalid summary controls",
        )
        _require(previous == previous_record and 1 <= count <= 25, "invalid summary link/count")
        _require(
            (following == 0) == (record == backward), "summary tail disagrees with file record"
        )
        for index in range(int(count)):
            start, stop, target, center, frame, kind, first, last = struct.unpack_from(
                "<ddiiiiii", block, 24 + index * 40
            )
            _require(
                math.isfinite(start) and math.isfinite(stop) and start <= stop,
                "invalid segment span",
            )
            _require(kind == 2 and frame == 1, "only type-2 ICRF segments are supported")
            _require(target > 0 and center >= 0 and target != center, "invalid body identifiers")
            _require(
                first > size // 8 and first <= last and last * 8 <= source_size,
                "invalid data addresses",
            )
            rows.append(
                {
                    "start_et": start,
                    "stop_et": stop,
                    "target": target,
                    "center": center,
                    "frame": frame,
                    "type": kind,
                    "first_word": first,
                    "last_word": last,
                    "name": block[BLOCK + index * 40 : BLOCK + (index + 1) * 40],
                }
            )
        previous_record, record = record, int(following)
    _require(len({_row_key(row) for row in rows}) == len(rows), "duplicate source descriptors")
    for row in rows:
        for index_record in seen:
            _require(
                row["last_word"] * 8 <= (index_record - 1) * BLOCK
                or (row["first_word"] - 1) * 8 >= (index_record + 1) * BLOCK,
                "data overlaps an index record",
            )
    return forward, rows


def _coverage(segments: list[dict[str, Any]], start: float, stop: float) -> None:
    targets = {seg["target"] for seg in segments}
    parents: dict[int, int] = {}
    for target in targets:
        spans = sorted(
            (max(start, s["start_et"]), min(stop, s["stop_et"]))
            for s in segments
            if s["target"] == target
        )
        cursor = start
        for begin, end in spans:
            _require(begin <= cursor and begin <= end, "body coverage has a gap")
            cursor = max(cursor, end)
        _require(cursor >= stop, "body coverage is incomplete")
        centers = {s["center"] for s in segments if s["target"] == target}
        _require(len(centers) == 1, "body center changes across segments")
        parents[target] = next(iter(centers))
    _require(
        all(center == 0 or center in targets for center in parents.values()), "missing center body"
    )
    for target in targets:
        seen: set[int] = set()
        while target:
            _require(target not in seen, "cyclic body centers")
            seen.add(target)
            target = parents[target]


def _load(part: dict[str, Any], loader: Callable[[dict[str, Any]], bytes]) -> bytes:
    data = loader(part)
    _require(isinstance(data, bytes) and len(data) == part["size"], "incomplete data range")
    _require(hashlib.sha256(data).hexdigest() == part["sha256"], "data range hash mismatch")
    return data


def _recipe(recipe: Any, require_digest: bool = True) -> dict[str, Any]:
    keys = {
        "schema_version",
        "source_url",
        "source_size",
        "source_sha256",
        "start_jd_tdb",
        "stop_jd_tdb",
        "prefix",
        "indexes",
        "segments",
        "sha256",
    }
    _require(isinstance(recipe, dict) and set(recipe) == keys, "invalid subset recipe fields")
    _require(
        _int(recipe["schema_version"], "schema version", 1) == 1,
        "unsupported subset recipe version",
    )
    _url(recipe["source_url"])
    total = _int(recipe["source_size"], "source size", BLOCK * 4)
    _require(total % BLOCK == 0 and total <= 1 << 34, "invalid source size")
    _sha(recipe["source_sha256"])
    if require_digest:
        _sha(recipe["sha256"])
    start = (_real(recipe["start_jd_tdb"], "start epoch") - J2000) * DAY
    stop = (_real(recipe["stop_jd_tdb"], "stop epoch") - J2000) * DAY
    _require(math.isfinite(start) and math.isfinite(stop) and start < stop, "invalid subset span")
    prefix = _part_spec(recipe["prefix"], total)
    _require(prefix["offset"] == 0 and prefix["size"] <= MAX_PREFIX, "invalid prefix range")
    indexes = recipe["indexes"]
    _require(isinstance(indexes, list) and len(indexes) < 128, "invalid extra index list")
    offsets = set()
    for item in indexes:
        part = _part_spec(item, total)
        _require(
            part["offset"] >= prefix["size"]
            and part["offset"] % BLOCK == 0
            and part["size"] == 2 * BLOCK
            and part["offset"] not in offsets,
            "invalid extra index range",
        )
        offsets.add(part["offset"])
    segments = recipe["segments"]
    _require(
        isinstance(segments, list) and 1 <= len(segments) <= 3200,
        "nonempty bounded segment list required",
    )
    segment_keys = {
        "target",
        "center",
        "frame",
        "type",
        "start_et",
        "stop_et",
        "first_word",
        "last_word",
        "init",
        "interval",
        "rsize",
        "records",
        "first_record",
        "record_count",
        "data",
    }
    output_size = prefix["size"] - 2 * BLOCK + ((len(segments) + 24) // 25) * 2 * BLOCK
    identities = set()
    for seg in segments:
        _require(
            isinstance(seg, dict) and set(seg) == segment_keys, "invalid segment recipe fields"
        )
        _int(seg["target"], "target", 1)
        _int(seg["center"], "center")
        _require(
            _int(seg["frame"], "frame", 1) == 1 and _int(seg["type"], "type", 1) == 2,
            "unsupported subset frame/type",
        )
        first = _int(seg["first_word"], "first word", 1)
        last = _int(seg["last_word"], "last word", first)
        _require(
            first > prefix["size"] // 8 and last * 8 <= total, "invalid original data addresses"
        )
        begin, end = _real(seg["start_et"], "segment start"), _real(seg["stop_et"], "segment stop")
        active_start, active_stop = max(begin, start), min(end, stop)
        _require(
            begin <= end and active_start <= active_stop, "segment does not overlap requested span"
        )
        identity = _row_key(seg)
        _require(identity not in identities, "duplicate subset descriptor")
        identities.add(identity)
        initial = _real(seg["init"], "initial epoch")
        interval = _real(seg["interval"], "interval")
        _require(interval > 0, "positive record interval required")
        size = _int(seg["rsize"], "record size", 5)
        records = _int(seg["records"], "record count", 1)
        _require(
            (size - 2) % 3 == 0 and size * records + 4 == last - first + 1,
            "invalid type-2 directory",
        )
        _require(
            initial <= begin and initial + interval * records >= end,
            "directory does not cover descriptor",
        )
        a = min(records - 1, math.floor((active_start - initial) / interval))
        b = min(records - 1, math.floor((active_stop - initial) / interval))
        _require(
            a >= 0
            and b >= a
            and _int(seg["first_record"], "first selected record") == a
            and _int(seg["record_count"], "selected record count", 1) == b - a + 1,
            "incorrect selected record bounds",
        )
        part = _part_spec(seg["data"], total)
        _require(
            part["offset"] == (first - 1 + a * size) * 8 and part["size"] == (b - a + 1) * size * 8,
            "selected range does not match directory",
        )
        output_size += part["size"] + 32
    _require(
        (output_size + BLOCK - 1) // BLOCK * BLOCK <= MAX_OUTPUT, "subset exceeds output limit"
    )
    _coverage(segments, start, stop)
    return dict(recipe)


def _write(recipe: dict[str, Any], loader: Callable[[dict[str, Any]], bytes], out: _Output) -> str:
    raw_prefix = _load(recipe["prefix"], loader)
    extra = {part["offset"] // BLOCK + 1: _load(part, loader) for part in recipe["indexes"]}
    used = set()

    def index(record: int) -> bytes:
        _require(record in extra, "missing linked index record")
        used.add(record)
        return extra[record]

    forward, original = _prefix_index(raw_prefix, recipe["source_size"], index)
    _require(used == set(extra), "unreferenced index data in recipe")
    source_rows = {_row_key(row): row for row in original}
    segments = recipe["segments"]
    for seg in segments:
        _require(_row_key(seg) in source_rows, "parent descriptor mismatch")
    pairs = (len(segments) + 24) // 25
    prefix = bytearray(raw_prefix[: (forward - 1) * BLOCK] + bytes(pairs * 2 * BLOCK))
    # NAIF Rules: modified kernels identify their last modifier, not the parent producer.
    comment = (
        "Modified by catoastro contributors; institution: catoastro project.\0"
        "Numerical subset; no scientific coefficient refitting.\0"
        f"Parent SHA-256: {recipe['source_sha256']}\0"
        f"Parent URL: {recipe['source_url']}\0"
        f"TDB JD span: {recipe['start_jd_tdb']} .. {recipe['stop_jd_tdb']}\0"
        "Producer credit and redistribution terms accompany the application.\0\x04"
    ).encode("ascii")
    capacity = (forward - 2) * BLOCK
    _require(len(comment) <= capacity, "modified-kernel metadata exceeds comment area")
    prefix[BLOCK : (forward - 1) * BLOCK] = comment.ljust(capacity, b"\0")
    prefix[16:76] = ("catoastro SPK subset " + recipe["source_sha256"][:32]).encode().ljust(60)
    struct.pack_into("<ii", prefix, 76, forward, forward + 2 * (pairs - 1))
    for pair in range(pairs):
        record = forward + pair * 2
        struct.pack_into(
            "<ddd",
            prefix,
            (record - 1) * BLOCK,
            record + 2 if pair + 1 < pairs else 0,
            record - 2 if pair else 0,
            min(25, len(segments) - pair * 25),
        )
    cursor = len(prefix) // 8 + 1
    start, stop = (recipe["start_jd_tdb"] - J2000) * DAY, (recipe["stop_jd_tdb"] - J2000) * DAY
    for i, seg in enumerate(segments):
        record, slot = forward + 2 * (i // 25), i % 25
        end = cursor + seg["data"]["size"] // 8 + 3
        _require(end < 2**31, "subset address overflow")
        struct.pack_into(
            "<ddiiiiii",
            prefix,
            (record - 1) * BLOCK + 24 + slot * 40,
            max(start, seg["start_et"]),
            min(stop, seg["stop_et"]),
            seg["target"],
            seg["center"],
            1,
            2,
            cursor,
            end,
        )
        prefix[record * BLOCK + slot * 40 : record * BLOCK + (slot + 1) * 40] = source_rows[
            _row_key(seg)
        ]["name"]
        cursor = end + 1
    struct.pack_into("<i", prefix, 84, cursor)
    digest = hashlib.sha256()

    def write(data: bytes) -> None:
        out.write(data)
        digest.update(data)

    write(bytes(prefix))
    for seg in segments:
        data = _load(seg["data"], loader)
        _require(
            all(math.isfinite(v[0]) for v in struct.iter_unpack("<d", data)),
            "non-finite coefficients",
        )
        for i in range(seg["record_count"]):
            mid, radius = struct.unpack_from("<dd", data, i * seg["rsize"] * 8)
            expected = seg["init"] + (seg["first_record"] + i + 0.5) * seg["interval"]
            _require(
                mid == expected and radius == seg["interval"] / 2,
                "record time normalization mismatch",
            )
        write(data)
        write(
            struct.pack(
                "<4d",
                seg["init"] + seg["first_record"] * seg["interval"],
                seg["interval"],
                seg["rsize"],
                seg["record_count"],
            )
        )
    write(bytes(-out.tell() % BLOCK))
    out.flush()
    return digest.hexdigest()


def materialize(
    recipe: dict[str, Any], loader: Callable[[dict[str, Any]], bytes], dest: Path
) -> str:
    """Verify all selected input bytes and atomically write only the exact pinned output."""
    checked = _recipe(recipe)
    dest.parent.mkdir(parents=True, exist_ok=True)
    temp: Path | None = None
    try:
        with tempfile.NamedTemporaryFile(
            dir=dest.parent, prefix=dest.name + ".", suffix=".partial", mode="w+b", delete=False
        ) as out:
            temp = Path(out.name)
            actual = _write(checked, loader, out)
            _require(actual == checked["sha256"], "derived kernel hash mismatch")
            os.fsync(out.fileno())
        temp.replace(dest)
        return actual
    finally:
        if temp is not None:
            temp.unlink(missing_ok=True)


def make_recipe(
    source: Path, url: str, start_jd: float, stop_jd: float, targets: tuple[int, ...]
) -> dict[str, Any]:
    """Author a pinned recipe from a complete local numeric kernel; no code is run."""
    _url(url)
    start, stop = (
        (_real(start_jd, "start epoch") - J2000) * DAY,
        (_real(stop_jd, "stop epoch") - J2000) * DAY,
    )
    _require(
        math.isfinite(start) and math.isfinite(stop) and start < stop and bool(targets),
        "nonempty finite span and target list required",
    )
    for target in targets:
        _int(target, "requested body", 1)
    total = source.stat().st_size
    with source.open("rb") as stream:
        head = stream.read(BLOCK)
        _require(len(head) == BLOCK, "truncated file record")
        forward = struct.unpack_from("<i", head, 76)[0]
        _require(3 <= forward <= MAX_PREFIX // BLOCK - 1, "invalid summary location")
        stream.seek(0)
        prefix = stream.read((forward + 1) * BLOCK)
        indexes = []

        def get_index(record: int) -> bytes:
            offset = (record - 1) * BLOCK
            _require(
                offset >= len(prefix) and offset + 2 * BLOCK <= total, "linked index outside source"
            )
            stream.seek(offset)
            data = stream.read(2 * BLOCK)
            indexes.append(_part(offset, data))
            return data

        _, rows = _prefix_index(prefix, total, get_index)
        selected, pending = set(targets), list(targets)
        while pending:
            target = pending.pop()
            matching = [row for row in rows if row["target"] == target]
            _require(bool(matching), "requested body is absent")
            for row in matching:
                center = row["center"]
                if center and center not in selected:
                    selected.add(center)
                    pending.append(center)
        chosen = [
            row
            for row in rows
            if row["target"] in selected and row["start_et"] <= stop and row["stop_et"] >= start
        ]
        _require({row["target"] for row in chosen} == selected, "missing body coverage")
        _coverage(chosen, start, stop)
        stream.seek(0)
        parent_sha = hashlib.file_digest(stream, "sha256").hexdigest()
        segments = []
        for row in chosen:
            stream.seek((row["last_word"] - 4) * 8)
            initial, interval, size_value, count_value = struct.unpack("<4d", stream.read(32))
            _require(
                math.isfinite(initial) and math.isfinite(interval) and interval > 0,
                "invalid source directory epochs",
            )
            _require(
                math.isfinite(size_value)
                and size_value.is_integer()
                and size_value >= 5
                and math.isfinite(count_value)
                and count_value.is_integer()
                and count_value >= 1,
                "invalid source record directory",
            )
            size, count = int(size_value), int(count_value)
            a = min(count - 1, math.floor((max(start, row["start_et"]) - initial) / interval))
            b = min(count - 1, math.floor((min(stop, row["stop_et"]) - initial) / interval))
            _require(
                0 <= a <= b and (b - a + 1) * size * 8 <= MAX_PART, "invalid selected source range"
            )
            offset = (row["first_word"] - 1 + a * size) * 8
            stream.seek(offset)
            data = stream.read((b - a + 1) * size * 8)
            seg = {key: value for key, value in row.items() if key != "name"}
            seg.update(
                {
                    "init": initial,
                    "interval": interval,
                    "rsize": size,
                    "records": count,
                    "first_record": a,
                    "record_count": b - a + 1,
                    "data": _part(offset, data),
                }
            )
            segments.append(seg)
        recipe = {
            "schema_version": 1,
            "source_url": url,
            "source_size": total,
            "source_sha256": parent_sha,
            "start_jd_tdb": start_jd,
            "stop_jd_tdb": stop_jd,
            "prefix": _part(0, prefix),
            "indexes": indexes,
            "segments": segments,
            "sha256": "",
        }
        checked = _recipe(recipe, require_digest=False)

        def load(part: dict[str, Any]) -> bytes:
            stream.seek(part["offset"])
            return stream.read(part["size"])

        with tempfile.TemporaryFile(mode="w+b") as output:
            recipe["sha256"] = _write(checked, load, output)
    return recipe
