# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Independent Chebyshev fitting primitives and a numeric JPL SPK type-2 reader.

Only the public NAIF format and polynomial identities are used. No plan404 or
SPICE implementation source is used. NumPy supplies bounded array arithmetic,
not a BLAS solver; transform accumulation has an explicit, fixed operation order.
"""

from __future__ import annotations

import hashlib
import json
import math
import mmap
import os
import struct
import tempfile
from contextlib import suppress
from dataclasses import dataclass
from decimal import Decimal, localcontext
from functools import lru_cache
from pathlib import Path
from typing import Any, Protocol

import numpy as np
from numpy.typing import NDArray

from .spk_subset import BLOCK, DAY, J2000, SpkError, _prefix_index, _require

FloatArray = NDArray[np.float64]


def _atan(value: Decimal) -> Decimal:
    term, result, square = value, value, value * value
    index = 1
    while abs(term) > Decimal("1e-110"):
        term *= -square
        result += term / (2 * index + 1)
        index += 1
    return result


def _cos(value: Decimal) -> Decimal:
    term = result = Decimal(1)
    index = 1
    while abs(term) > Decimal("1e-100"):
        term *= -(value * value) / ((2 * index - 1) * (2 * index))
        result += term
        index += 1
    return result


@lru_cache(maxsize=32)
def chebyshev_grid(degree: int) -> tuple[FloatArray, FloatArray]:
    """Gauss nodes / discrete-orthogonality weights, rounded from Decimal math."""
    _require(type(degree) is int and 1 <= degree <= 32, "supported polynomial degree required")
    size = degree + 1
    nodes = np.empty(size, dtype=np.float64)
    weights = np.empty((size, size), dtype=np.float64)
    with localcontext() as context:
        context.prec = 120
        pi = 16 * _atan(Decimal(1) / 5) - 4 * _atan(Decimal(1) / 239)
        for column in range(size):
            theta = (Decimal(column) + Decimal("0.5")) * pi / size
            nodes[column] = float(_cos(theta))
            for order in range(size):
                weights[order, column] = float(
                    _cos(order * theta) * (1 if order == 0 else 2) / size
                )
    nodes.flags.writeable = False
    weights.flags.writeable = False
    return nodes, weights


def fit_coefficients(samples: FloatArray) -> FloatArray:
    """Fit independent x/y/z samples at Gauss nodes; no least-squares/BLAS call."""
    _require(samples.ndim == 3 and samples.shape[2] == 3, "samples require (segments,nodes,3)")
    _require(bool(np.isfinite(samples).all()), "finite samples required")
    _, weights = chebyshev_grid(samples.shape[1] - 1)
    count, nodes, _ = samples.shape
    coefficients = np.zeros((count, 3, nodes), dtype=np.float64)
    for order in range(nodes):
        for column in range(nodes):
            coefficients[:, :, order] += samples[:, column, :] * weights[order, column]
    return coefficients


def evaluate_coefficients(coefficients: FloatArray, x: FloatArray) -> tuple[FloatArray, FloatArray]:
    """Evaluate the defining three-term recurrence and its derivative."""
    _require(
        coefficients.ndim == 3 and coefficients.shape[:2] == (len(x), 3),
        "coefficient/evaluation dimensions disagree",
    )
    _require(coefficients.shape[2] >= 2, "at least a linear polynomial required")
    _require(
        bool(np.isfinite(coefficients).all()) and bool(np.isfinite(x).all()),
        "finite inputs required",
    )
    _require(bool((np.abs(x) <= 1.000000000001).all()), "evaluation outside polynomial interval")
    previous = np.ones(len(x), dtype=np.float64)
    current = x.copy()
    previous_rate = np.zeros(len(x), dtype=np.float64)
    current_rate = np.ones(len(x), dtype=np.float64)
    position = coefficients[:, :, 0].copy() + coefficients[:, :, 1] * x[:, None]
    derivative = coefficients[:, :, 1].copy()
    for order in range(2, coefficients.shape[2]):
        following = 2 * x * current - previous
        following_rate = 2 * current + 2 * x * current_rate - previous_rate
        position += coefficients[:, :, order] * following[:, None]
        derivative += coefficients[:, :, order] * following_rate[:, None]
        previous, current = current, following
        previous_rate, current_rate = current_rate, following_rate
    return position, derivative


class Kernel:
    """Read only numeric, little-endian, type-2 ICRF SPK data with explicit bounds."""

    def __init__(self, path: Path) -> None:
        self._stream = path.open("rb")
        self._map: mmap.mmap | None = None
        self._segments: dict[int, list[dict[str, Any]]] = {}
        try:
            size = path.stat().st_size
            _require(size >= 3 * BLOCK and size % BLOCK == 0, "invalid kernel size")
            self._map = mmap.mmap(self._stream.fileno(), 0, access=mmap.ACCESS_READ)
            forward = struct.unpack_from("<i", self._map, 76)[0]
            _require(3 <= forward <= 1023, "invalid SPK prefix")
            prefix = self._map[: (forward + 1) * BLOCK]
            _, rows = _prefix_index(
                prefix, size, lambda record: self._map_bytes((record - 1) * BLOCK, 2 * BLOCK)
            )
            for row in rows:
                init, interval, record_size, count = struct.unpack_from(
                    "<4d", self._map, (row["last_word"] - 4) * 8
                )
                _require(
                    all(math.isfinite(value) for value in (init, interval, record_size, count)),
                    "nonfinite type-2 directory",
                )
                _require(
                    interval > 0
                    and record_size.is_integer()
                    and count.is_integer()
                    and 8 <= record_size <= 197
                    and count >= 1
                    and (int(record_size) - 2) % 3 == 0,
                    "invalid type-2 directory",
                )
                width, records = int(record_size), int(count)
                _require(
                    width * records + 4 == row["last_word"] - row["first_word"] + 1,
                    "type-2 directory/address mismatch",
                )
                _require(
                    init <= row["start_et"] <= row["stop_et"] <= init + records * interval,
                    "descriptor span exceeds record coverage",
                )
                matrix = np.ndarray(
                    (records, width),
                    dtype="<f8",
                    buffer=self._map,
                    offset=(row["first_word"] - 1) * 8,
                )
                _require(bool(np.isfinite(matrix).all()), "nonfinite numeric kernel")
                expected = init + (np.arange(records, dtype=np.float64) + 0.5) * interval
                _require(
                    bool((matrix[:, 0] == expected).all())
                    and bool((matrix[:, 1] == interval / 2).all()),
                    "invalid record time normalization",
                )
                row.update(
                    init=init, interval=interval, matrix=matrix, records=records, width=width
                )
                self._segments.setdefault(row["target"], []).append(row)
            self.start = (
                J2000
                + float(
                    max(min(row["start_et"] for row in body) for body in self._segments.values())
                )
                / DAY
            )
            self.stop = (
                J2000
                + float(
                    min(max(row["stop_et"] for row in body) for body in self._segments.values())
                )
                / DAY
            )
            for rows_for_target in self._segments.values():
                _require(
                    len({row["center"] for row in rows_for_target}) == 1, "changing center body"
                )
        except Exception:
            # Local arrays can still export the mapping while an exception unwinds.
            self._segments.clear()
            self._stream.close()
            raise

    def _map_bytes(self, offset: int, size: int) -> bytes:
        mapping = self._map
        if mapping is None:
            raise SpkError("kernel is closed")
        return mapping[offset : offset + size]

    def close(self) -> None:
        self._segments.clear()
        if self._map is not None:
            self._map.close()
            self._map = None
        self._stream.close()

    def __enter__(self) -> Kernel:
        return self

    def __exit__(self, *unused: Any) -> None:
        self.close()

    def _absolute(
        self,
        target: int,
        jd: FloatArray,
        memo: dict[int, tuple[FloatArray, FloatArray]],
        seen: set[int],
    ) -> tuple[FloatArray, FloatArray]:
        if target in memo:
            return memo[target]
        _require(target not in seen, "cyclic center chain")
        if target == 0:
            result = (np.zeros((len(jd), 3)), np.zeros((len(jd), 3)))
            memo[target] = result
            return result
        _require(target in self._segments, "body absent from kernel")
        seen = seen | {target}
        position = np.zeros((len(jd), 3), dtype=np.float64)
        velocity = np.zeros((len(jd), 3), dtype=np.float64)
        covered = np.zeros(len(jd), dtype=np.bool_)
        et = (jd - J2000) * DAY
        rows = self._segments[target]
        for row in reversed(rows):
            mask = (et >= row["start_et"]) & (et <= row["stop_et"]) & ~covered
            if not mask.any():
                continue
            selected = et[mask]
            indices = np.floor((selected - row["init"]) / row["interval"]).astype(np.int64)
            indices = np.clip(indices, 0, row["records"] - 1)
            records = row["matrix"][indices]
            x = (selected - records[:, 0]) / records[:, 1]
            coefficients = records[:, 2:].reshape(len(selected), 3, (row["width"] - 2) // 3)
            values, rates = evaluate_coefficients(coefficients, x)
            position[mask] = values
            velocity[mask] = rates / records[:, 1, None] * DAY
            covered |= mask
        _require(bool(covered.all()), "date outside body coverage")
        parent_position, parent_velocity = self._absolute(rows[0]["center"], jd, memo, seen)
        result = (position + parent_position, velocity + parent_velocity)
        memo[target] = result
        return result

    def state(self, target: int, center: int, jd: FloatArray) -> tuple[FloatArray, FloatArray]:
        """Return geometric ICRF km and km/day at TDB Julian dates."""
        _require(self._map is not None, "kernel is closed")
        _require(
            jd.ndim == 1 and len(jd) > 0 and bool(np.isfinite(jd).all()),
            "finite date vector required",
        )
        _require(
            type(target) is int and type(center) is int and target >= 0 and center >= 0,
            "nonnegative integer body IDs required",
        )
        memo: dict[int, tuple[FloatArray, FloatArray]] = {}
        position, velocity = self._absolute(target, jd, memo, set())
        observer, observer_velocity = self._absolute(center, jd, memo, set())
        return position - observer, velocity - observer_velocity


class StateSource(Protocol):
    def state(self, target: int, center: int, jd: FloatArray) -> tuple[FloatArray, FloatArray]: ...


class Ephemeris:
    """A time-ordered set of separately verified JPL parent/subset files."""

    def __init__(self, paths: tuple[Path, ...]) -> None:
        _require(bool(paths), "at least one numeric kernel required")
        self.kernels: list[Kernel] = []
        try:
            for path in paths:
                self.kernels.append(Kernel(path))
        except Exception:
            self.close()
            raise

    def close(self) -> None:
        for kernel in self.kernels:
            kernel.close()
        self.kernels.clear()

    def __enter__(self) -> Ephemeris:
        return self

    def __exit__(self, *unused: Any) -> None:
        self.close()

    def state(self, target: int, center: int, jd: FloatArray) -> tuple[FloatArray, FloatArray]:
        _require(
            jd.ndim == 1 and len(jd) > 0 and bool(np.isfinite(jd).all()),
            "finite date vector required",
        )
        positions = np.zeros((len(jd), 3), dtype=np.float64)
        velocities = np.zeros((len(jd), 3), dtype=np.float64)
        covered = np.zeros(len(jd), dtype=np.bool_)
        for kernel in self.kernels:
            mask = (jd >= kernel.start) & (jd <= kernel.stop) & ~covered
            if mask.any():
                values, rates = kernel.state(target, center, jd[mask])
                positions[mask], velocities[mask] = values, rates
                covered |= mask
        _require(bool(covered.all()), "date outside combined ephemeris coverage")
        return positions, velocities


@dataclass(frozen=True)
class FittedSegment:
    start: float
    stop: float
    coefficients: FloatArray
    error_km: float


def fit_segments(
    source: StateSource,
    target: int,
    center: int,
    start: float,
    stop: float,
    max_days: float,
    tolerance_km: float,
    *,
    degree: int = 18,
    batch_size: int = 512,
) -> list[FittedSegment]:
    """Fit from independent state samples, quantize, validate, then adaptively split.

    The checked error must be below HALF the advertised budget. Neither missing
    samples nor an unattainable tolerance can silently accept a segment.
    """
    _require(
        all(math.isfinite(value) for value in (start, stop, max_days, tolerance_km))
        and start < stop
        and max_days > 0
        and tolerance_km > 0,
        "positive finite fit span/budgets required",
    )
    _require(type(batch_size) is int and 1 <= batch_size <= 4096, "bounded fit batch required")
    nodes, _ = chebyshev_grid(degree)
    validation = np.linspace(-1.0, 1.0, 2 * degree + 5)
    number = math.ceil((stop - start) / max_days)
    _require(number <= 2_000_000, "excessive initial segment count")
    pending = [
        (start + index * max_days, min(stop, start + (index + 1) * max_days))
        for index in range(number)
    ]
    result: list[FittedSegment] = []
    cursor = 0
    while cursor < len(pending):
        batch = pending[cursor : cursor + batch_size]
        cursor += len(batch)
        starts = np.array([interval[0] for interval in batch], dtype=np.float64)
        stops = np.array([interval[1] for interval in batch], dtype=np.float64)
        spans = stops - starts
        dates = starts[:, None] + (nodes[None, :] + 1) * spans[:, None] / 2
        samples, _ = source.state(target, center, dates.ravel())
        _require(samples.shape == (dates.size, 3), "state provider returned incomplete samples")
        coefficients = fit_coefficients(samples.reshape(len(batch), len(nodes), 3))
        coefficients[:, :, 1:] = coefficients[:, :, 1:].astype(np.float32).astype(np.float64)
        _require(bool(np.isfinite(coefficients).all()), "nonfinite quantized coefficients")
        dates = starts[:, None] + (validation[None, :] + 1) * spans[:, None] / 2
        exact, _ = source.state(target, center, dates.ravel())
        predicted, _ = evaluate_coefficients(
            np.repeat(coefficients, len(validation), axis=0), np.tile(validation, len(batch))
        )
        error2 = np.sum((predicted - exact) ** 2, axis=1).reshape(len(batch), len(validation))
        _require(bool(np.isfinite(error2).all()), "nonfinite fit validation")
        maximum2 = np.max(error2, axis=1)
        for index, (begin, end) in enumerate(batch):
            if maximum2[index] <= (tolerance_km / 2) ** 2:
                result.append(
                    FittedSegment(
                        begin, end, coefficients[index].copy(), math.sqrt(float(maximum2[index]))
                    )
                )
            else:
                _require(
                    end - begin > 0.0625 and len(pending) < 2_000_000,
                    "requested fit tolerance cannot be met within bounds",
                )
                middle = begin + (end - begin) / 2
                pending.extend([(begin, middle), (middle, end)])
    result.sort(key=lambda record: record.start)
    return result


MODEL_DTYPE = np.dtype(
    [
        ("start", "<f8"),
        ("stop", "<f8"),
        ("axes", [("constant", "<f8"), ("higher", "<f4", (18,))], (3,)),
    ]
)
MODEL_HEADER = struct.Struct("<8sIIII2d")
MODEL_BODY = struct.Struct("<iiII")


def _model_metadata(metadata: Any) -> bytes:
    _require(isinstance(metadata, dict), "model metadata object required")
    _require(
        all(
            metadata.get(key) == value
            for key, value in (
                ("frame", "ICRF"),
                ("time_scale", "TDB"),
                ("units", "km"),
                ("producer", "catoastro contributors"),
                ("degree", 18),
                ("record_size", 256),
            )
        ),
        "unsupported model frame/time/units/producer",
    )
    try:
        encoded = json.dumps(
            metadata, sort_keys=True, separators=(",", ":"), allow_nan=False
        ).encode("utf-8")
    except (TypeError, ValueError) as exc:
        raise SpkError("invalid model metadata") from exc
    _require(len(encoded) <= 65536, "excessive model metadata")
    return encoded


def _model_graph(bodies: dict[int, tuple[int, int, int]]) -> None:
    _require(1 <= len(bodies) <= 64, "bounded nonempty body set required")
    for target, (center, _, _) in bodies.items():
        _require(
            type(target) is int
            and 0 < target < 2**31
            and type(center) is int
            and 0 <= center < 2**31,
            "invalid model body identifier",
        )
        seen: set[int] = set()
        cursor = target
        while cursor:
            _require(cursor in bodies and cursor not in seen, "missing or cyclic model center")
            seen.add(cursor)
            cursor = bodies[cursor][0]


def write_model(
    bodies: dict[int, tuple[int, list[FittedSegment]]],
    metadata: dict[str, Any],
    dest: Path,
) -> str:
    """Write canonical little-endian 256-byte records; errors never promote output."""
    encoded = _model_metadata(metadata)
    _require(MODEL_DTYPE.itemsize == 256, "unexpected numeric record layout")
    _require(bool(bodies), "nonempty fitted model required")
    table: dict[int, tuple[int, int, int]] = {}
    count = 0
    starts, stops = [], []
    for target in sorted(bodies):
        center, segments = bodies[target]
        _require(bool(segments), "body has no coefficient records")
        table[target] = (center, count, len(segments))
        count += len(segments)
        starts.append(segments[0].start)
        stops.append(segments[-1].stop)
        previous: float | None = None
        for segment in segments:
            _require(
                math.isfinite(segment.start)
                and math.isfinite(segment.stop)
                and segment.start < segment.stop,
                "invalid fitted segment span",
            )
            _require(previous is None or previous == segment.start, "fitted coverage gap/overlap")
            _require(
                segment.coefficients.shape == (3, 19)
                and bool(np.isfinite(segment.coefficients).all()),
                "invalid fitted coefficients",
            )
            previous = segment.stop
    _require(1 <= count <= 2_000_000, "excessive model record count")
    _require(len(set(starts)) == len(set(stops)) == 1, "body coverage spans differ")
    _model_graph(table)
    header = MODEL_HEADER.pack(b"CATOEPH1", len(encoded), len(table), count, 0, starts[0], stops[0])
    body_table = b"".join(MODEL_BODY.pack(target, *table[target]) for target in sorted(table))
    dest.parent.mkdir(parents=True, exist_ok=True)
    temporary: Path | None = None
    digest = hashlib.sha256()
    try:
        with tempfile.NamedTemporaryFile(
            dir=dest.parent, prefix=dest.name + ".", suffix=".partial", delete=False
        ) as stream:
            temporary = Path(stream.name)
            for chunk in (header, encoded, body_table):
                stream.write(chunk)
                digest.update(chunk)
            for target in sorted(table):
                segments = bodies[target][1]
                records = np.empty(len(segments), dtype=MODEL_DTYPE)
                for index, segment in enumerate(segments):
                    records["start"][index], records["stop"][index] = segment.start, segment.stop
                    records["axes"]["constant"][index] = segment.coefficients[:, 0]
                    records["axes"]["higher"][index] = segment.coefficients[:, 1:]
                _require(
                    bool(np.isfinite(records["axes"]["higher"]).all()),
                    "coefficient quantization overflow",
                )
                chunk = records.tobytes(order="C")
                stream.write(chunk)
                digest.update(chunk)
            stream.flush()
            os.fsync(stream.fileno())
        temporary.replace(dest)
        return digest.hexdigest()
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)


class Model:
    """Strict reader/evaluator for the independent coefficient model, km and km/day."""

    def __init__(self, path: Path) -> None:
        self._stream = path.open("rb")
        self._map: mmap.mmap | None = None
        self._records: NDArray[Any] | None = None
        self._bodies: dict[int, tuple[int, int, int]] = {}
        try:
            size = path.stat().st_size
            _require(MODEL_HEADER.size <= size <= 1 << 30, "invalid fitted model size")
            self._map = mmap.mmap(self._stream.fileno(), 0, access=mmap.ACCESS_READ)
            magic, info_size, body_count, record_count, flags, self.start, self.stop = (
                MODEL_HEADER.unpack_from(self._map)
            )
            _require(
                magic == b"CATOEPH1" and flags == 0, "unknown fitted model magic/version/flags"
            )
            _require(
                1 <= info_size <= 65536
                and 1 <= body_count <= 64
                and 1 <= record_count <= 2_000_000,
                "invalid fitted model counts",
            )
            _require(
                math.isfinite(self.start) and math.isfinite(self.stop) and self.start < self.stop,
                "invalid fitted model epoch span",
            )
            table_offset = MODEL_HEADER.size + info_size
            data_offset = table_offset + body_count * MODEL_BODY.size
            _require(data_offset + record_count * 256 == size, "fitted model byte count mismatch")
            self.metadata = json.loads(self._map[MODEL_HEADER.size : table_offset].decode("utf-8"))
            _model_metadata(self.metadata)
            previous, cursor = 0, 0
            for index in range(body_count):
                target, center, first, count = MODEL_BODY.unpack_from(
                    self._map, table_offset + index * MODEL_BODY.size
                )
                _require(
                    target > previous
                    and first == cursor
                    and count > 0
                    and first + count <= record_count,
                    "invalid fitted body table",
                )
                self._bodies[target] = (center, first, count)
                previous, cursor = target, first + count
            _require(cursor == record_count, "unreferenced fitted records")
            _model_graph(self._bodies)
            self._records = np.ndarray(
                (record_count,), dtype=MODEL_DTYPE, buffer=self._map, offset=data_offset
            )
            _require(
                bool(np.isfinite(self._records["axes"]["constant"]).all())
                and bool(np.isfinite(self._records["axes"]["higher"]).all()),
                "nonfinite fitted coefficients",
            )
            for _, first, count in self._bodies.values():
                records = self._records[first : first + count]
                _require(
                    bool(np.isfinite(records["start"]).all())
                    and bool(np.isfinite(records["stop"]).all())
                    and bool((records["start"] < records["stop"]).all()),
                    "invalid fitted record dates",
                )
                _require(
                    records["start"][0] == self.start
                    and records["stop"][-1] == self.stop
                    and bool((records["stop"][:-1] == records["start"][1:]).all()),
                    "fitted coverage gap/overlap",
                )
        except Exception:
            self._records = None
            if self._map is not None:
                # A failing constructor's temporary NumPy view releases it on unwind.
                with suppress(BufferError):
                    self._map.close()
                self._map = None
            self._stream.close()
            raise

    def close(self) -> None:
        self._records = None
        if self._map is not None:
            self._map.close()
            self._map = None
        self._stream.close()

    def __enter__(self) -> Model:
        return self

    def __exit__(self, *unused: Any) -> None:
        self.close()

    def _absolute(
        self, target: int, jd: FloatArray, memo: dict[int, tuple[FloatArray, FloatArray]]
    ) -> tuple[FloatArray, FloatArray]:
        if target in memo:
            return memo[target]
        if target == 0:
            return np.zeros((len(jd), 3)), np.zeros((len(jd), 3))
        _require(target in self._bodies, "body absent from fitted model")
        if self._records is None:
            raise SpkError("fitted model is closed")
        center, first, count = self._bodies[target]
        records = self._records[first : first + count]
        indices = np.searchsorted(records["start"], jd, side="right") - 1
        _require(bool((indices >= 0).all()), "date before fitted coverage")
        selected = records[indices]
        _require(bool((jd <= selected["stop"]).all()), "date after fitted coverage")
        spans = selected["stop"] - selected["start"]
        x = (jd - selected["start"]) * 2 / spans - 1
        coefficients = np.empty((len(jd), 3, 19), dtype=np.float64)
        coefficients[:, :, 0] = selected["axes"]["constant"]
        coefficients[:, :, 1:] = selected["axes"]["higher"]
        positions, rates = evaluate_coefficients(coefficients, x)
        rates *= 2 / spans[:, None]
        observer, observer_rates = self._absolute(center, jd, memo)
        result = (positions + observer, rates + observer_rates)
        memo[target] = result
        return result

    def state(self, target: int, center: int, jd: FloatArray) -> tuple[FloatArray, FloatArray]:
        _require(self._records is not None, "fitted model is closed")
        _require(
            jd.ndim == 1 and len(jd) > 0 and bool(np.isfinite(jd).all()),
            "finite fitted dates required",
        )
        _require(
            type(target) is int and type(center) is int and target >= 0 and center >= 0,
            "nonnegative fitted body IDs required",
        )
        _require(bool(((jd >= self.start) & (jd <= self.stop)).all()), "date outside fitted model")
        memo: dict[int, tuple[FloatArray, FloatArray]] = {}
        positions, rates = self._absolute(target, jd, memo)
        observer, observer_rates = self._absolute(center, jd, memo)
        return positions - observer, rates - observer_rates
