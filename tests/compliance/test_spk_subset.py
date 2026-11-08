# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import copy
import hashlib
import json
import struct
from itertools import pairwise
from pathlib import Path
from typing import Any

import pytest

from tools.data_pipeline.spk_subset import SpkError, make_recipe, materialize


def kernel(path: Path) -> bytes:
    prefix = bytearray(4096)
    prefix[:8] = b"DAF/SPK "
    struct.pack_into("<ii", prefix, 8, 2, 6)
    prefix[16:76] = b"Synthetic numeric fixture".ljust(60)
    struct.pack_into("<ii", prefix, 76, 3, 3)
    prefix[88:96] = b"LTL-IEEE"
    prefix[1024:1040] = b"fixture comment\x04"
    struct.pack_into("<ddd", prefix, 2048, 0, 0, 4)
    content = bytearray()
    cursor = 513
    for index, (target, center) in enumerate([(10, 0), (3, 0), (399, 3), (1, 0)]):
        data = []
        for record in range(3):
            data += [
                (record + 0.5) * 20 * 86400,
                10 * 86400,
                target * 10 + record,
                2,
                0.5,
                -target * 2,
                0,
                1,
                target + record,
                -3,
                0,
            ]
        data += [0, 20 * 86400, 11, 3]
        stop = cursor + len(data) - 1
        struct.pack_into(
            "<ddiiiiii",
            prefix,
            2072 + index * 40,
            0,
            60 * 86400,
            target,
            center,
            1,
            2,
            cursor,
            stop,
        )
        prefix[3072 + index * 40 : 3112 + index * 40] = f"fixture-{target}".encode().ljust(40)
        content += struct.pack("<" + "d" * len(data), *data)
        cursor = stop + 1
    struct.pack_into("<i", prefix, 84, cursor)
    result = bytes(prefix + content)
    result += bytes(-len(result) % 1024)
    path.write_bytes(result)
    return result


def descriptor_rows(data: bytes) -> list[tuple[float | int, ...]]:
    record = struct.unpack_from("<i", data, 76)[0]
    rows: list[tuple[float | int, ...]] = []
    seen = set()
    while record:
        assert record not in seen
        seen.add(record)
        offset = (record - 1) * 1024
        following, _, count = struct.unpack_from("<ddd", data, offset)
        rows.extend(
            struct.unpack_from("<ddiiiiii", data, offset + 24 + index * 40)
            for index in range(int(count))
        )
        record = int(following)
    return rows


def split_kernel(path: Path, parts: int) -> bytes:
    bodies = [(10, 0), (3, 0), (399, 3), (1, 0)]
    count = len(bodies) * parts
    first_count = 25 if count > 25 else count // 2
    prefix = bytearray(10 * 1024)
    prefix[:8] = b"DAF/SPK "
    struct.pack_into("<ii", prefix, 8, 2, 6)
    prefix[88:96] = b"LTL-IEEE"
    struct.pack_into("<ii", prefix, 76, 3, 9)
    prefix[1024:1040] = b"fixture comment\x04"
    struct.pack_into("<ddd", prefix, 2048, 9, 0, first_count)
    struct.pack_into("<ddd", prefix, 8192, 0, 3, count - first_count)
    content = bytearray()
    cursor = 1281
    for index in range(count):
        part = index // len(bodies)
        target, center = bodies[index % len(bodies)]
        initial = part * 30 * 86400
        data = []
        for rec in range(3):
            data += [
                initial + (rec + 0.5) * 10 * 86400,
                5 * 86400,
                target * 10 + part * 3 + rec,
                2,
                0.5,
                -target * 2,
                0,
                1,
                target + rec,
                -3,
                0,
            ]
        data += [initial, 10 * 86400, 11, 3]
        last = cursor + len(data) - 1
        block, slot = (2048, index) if index < first_count else (8192, index - first_count)
        struct.pack_into(
            "<ddiiiiii",
            prefix,
            block + 24 + slot * 40,
            initial,
            initial + 30 * 86400,
            target,
            center,
            1,
            2,
            cursor,
            last,
        )
        name = f"part-{part}-body-{target}".encode().ljust(40)
        prefix[block + 1024 + slot * 40 : block + 1024 + (slot + 1) * 40] = name
        content += struct.pack("<" + "d" * len(data), *data)
        cursor = last + 1
    struct.pack_into("<i", prefix, 84, cursor)
    result = bytes(prefix + content)
    result += bytes(-len(result) % 1024)
    path.write_bytes(result)
    return result


def recipe(tmp_path: Path) -> tuple[dict[str, Any], bytes]:
    path = tmp_path / "parent.bsp"
    data = kernel(path)
    result = make_recipe(
        path, "https://example.invalid/parent.bsp", 2451570.0, 2451580.0, (399, 10)
    )
    return result, data


def test_subset_preserves_selected_records_and_center_chain(tmp_path: Path) -> None:
    plan, source = recipe(tmp_path)
    out = tmp_path / "subset.bsp"
    requests = []

    def load(part: dict[str, Any]) -> bytes:
        requests.append(part)
        return source[part["offset"] : part["offset"] + part["size"]]

    digest = materialize(json.loads(json.dumps(plan)), load, out)
    data = out.read_bytes()
    assert digest == plan["sha256"] == hashlib.sha256(data).hexdigest()
    assert data[:8] == b"DAF/SPK " and len(data) % 1024 == 0
    assert b"Modified by catoastro contributors" in data[1024:2048]
    assert plan["source_sha256"].encode() in data[1024:2048]
    assert b"fixture comment" not in data[1024:2048], "modified producer attribution replaced"
    rows = descriptor_rows(data)
    assert {row[2] for row in rows} == {3, 399, 10}, "ancestors included, unused target omitted"
    old = {row[2]: row for row in descriptor_rows(source)}
    for row in rows:
        assert row[:2] == (25 * 86400, 35 * 86400)
        first, last = int(row[6]), int(row[7])
        directory = struct.unpack_from("<4d", data, (last - 4) * 8)
        assert directory == (20 * 86400, 20 * 86400, 11, 1)
        expected_offset = (int(old[row[2]][6]) - 1 + 11) * 8
        assert (
            data[(first - 1) * 8 : (first - 1 + 11) * 8]
            == source[expected_offset : expected_offset + 88]
        )
    assert len(requests) == 4, "prefix and one record block per selected body"


@pytest.mark.parametrize(
    "change", ["magic", "endian", "dimensions", "count", "linked", "kind", "frame", "address"]
)
def test_unsupported_or_malformed_parent_fails(tmp_path: Path, change: str) -> None:
    path = tmp_path / "parent.bsp"
    data = bytearray(kernel(path))
    if change == "magic":
        data[:8] = b"not SPK "
    if change == "endian":
        data[88:96] = b"BIG-IEEE"
    if change == "dimensions":
        struct.pack_into("<i", data, 8, 3)
    if change == "count":
        struct.pack_into("<d", data, 2064, 0)
    if change == "linked":
        struct.pack_into("<d", data, 2048, 6)
    if change == "kind":
        struct.pack_into("<i", data, 2072 + 28, 3)
    if change == "frame":
        struct.pack_into("<i", data, 2072 + 24, 2)
    if change == "address":
        struct.pack_into("<i", data, 2072 + 32, -1)
    path.write_bytes(data)
    with pytest.raises(SpkError):
        make_recipe(path, "https://example.invalid/a.bsp", 2451570.0, 2451580.0, (10,))


@pytest.mark.parametrize(
    "start,stop,targets",
    [
        (2451544.0, 2451580.0, (10,)),
        (2451570.0, 2451610.0, (10,)),
        (2451580.0, 2451570.0, (10,)),
        (float("nan"), 2451580.0, (10,)),
        (2451570.0, 2451580.0, ()),
        (2451570.0, 2451580.0, (999,)),
    ],
)
def test_invalid_span_or_bodies_fail(
    tmp_path: Path, start: float, stop: float, targets: tuple[int, ...]
) -> None:
    path = tmp_path / "parent.bsp"
    kernel(path)
    with pytest.raises(SpkError):
        make_recipe(path, "https://example.invalid/a.bsp", start, stop, targets)


@pytest.mark.parametrize(
    "fault", ["missing_digest", "wrong_digest", "short", "changed", "range", "unknown_version"]
)
def test_incomplete_or_changed_input_cannot_leave_output(tmp_path: Path, fault: str) -> None:
    plan, source = recipe(tmp_path)
    plan = copy.deepcopy(plan)
    if fault == "missing_digest":
        del plan["sha256"]
    if fault == "wrong_digest":
        plan["sha256"] = "0" * 64
    if fault == "range":
        plan["prefix"]["offset"] = 1
    if fault == "unknown_version":
        plan["schema_version"] = 99

    def load(part: dict[str, Any]) -> bytes:
        data = source[part["offset"] : part["offset"] + part["size"]]
        if fault == "short":
            return data[:-1]
        if fault == "changed":
            return b"!" + data[1:]
        return data

    out = tmp_path / "subset.bsp"
    with pytest.raises(SpkError):
        materialize(plan, load, out)
    assert not out.exists()


@pytest.mark.parametrize("field", ["version", "frame", "first_record", "record_count"])
def test_boolean_or_float_integer_fields_are_rejected(tmp_path: Path, field: str) -> None:
    plan, source = recipe(tmp_path)
    if field == "version":
        plan["schema_version"] = True
    elif field == "frame":
        plan["segments"][0]["frame"] = True
    elif field == "first_record":
        plan["segments"][0]["first_record"] = True
    else:
        plan["segments"][0]["record_count"] = 1.0
    with pytest.raises(SpkError):
        materialize(
            plan,
            lambda part: source[part["offset"] : part["offset"] + part["size"]],
            tmp_path / "out.bsp",
        )


@pytest.mark.parametrize(
    "url", ["http://example.invalid/a", "https://user:pass@example.invalid/a", "https://["]
)
def test_source_url_must_be_public_https(tmp_path: Path, url: str) -> None:
    path = tmp_path / "parent.bsp"
    kernel(path)
    with pytest.raises(SpkError):
        make_recipe(path, url, 2451570.0, 2451580.0, (10,))


def test_boolean_target_is_not_a_body_identifier(tmp_path: Path) -> None:
    path = tmp_path / "parent.bsp"
    kernel(path)
    with pytest.raises(SpkError):
        make_recipe(path, "https://example.invalid/a", 2451570.0, 2451580.0, (True,))


@pytest.mark.parametrize(
    "parts,targets,start,stop,expected",
    [(2, (399, 10), 15, 45, 6), (7, (1, 3, 399, 10), 5, 205, 28)],
)
def test_split_epochs_and_linked_summary_records_are_preserved(
    tmp_path: Path, parts: int, targets: tuple[int, ...], start: int, stop: int, expected: int
) -> None:
    path = tmp_path / "split.bsp"
    source = split_kernel(path, parts)
    plan = make_recipe(
        path, "https://example.invalid/split", 2451545.0 + start, 2451545.0 + stop, targets
    )
    out = tmp_path / "subset.bsp"
    materialize(plan, lambda p: source[p["offset"] : p["offset"] + p["size"]], out)
    rows = descriptor_rows(out.read_bytes())
    assert len(rows) == expected
    assert min(row[0] for row in rows) == start * 86400
    assert max(row[1] for row in rows) == stop * 86400
    for body in {row[2] for row in rows}:
        spans = sorted((row[0], row[1]) for row in rows if row[2] == body)
        assert spans[0][0] == start * 86400 and spans[-1][1] == stop * 86400
        assert all(a[1] == b[0] for a, b in pairwise(spans))
    assert b"Modified by catoastro contributors" in out.read_bytes()[1024:2048]


def test_nonfinite_polynomial_is_rejected(tmp_path: Path) -> None:
    path = tmp_path / "bad.bsp"
    data = bytearray(kernel(path))
    row = descriptor_rows(bytes(data))[0]
    struct.pack_into("<d", data, (int(row[6]) - 1 + 11 + 2) * 8, float("nan"))
    path.write_bytes(data)
    with pytest.raises(SpkError):
        make_recipe(path, "https://example.invalid/a", 2451570.0, 2451580.0, (10,))
