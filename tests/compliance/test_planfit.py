# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import struct
from pathlib import Path

import numpy as np
import pytest

from tests.compliance.test_spk_subset import kernel
from tools.data_pipeline.planfit import (
    Ephemeris,
    FittedSegment,
    Kernel,
    Model,
    chebyshev_grid,
    evaluate_coefficients,
    fit_coefficients,
    fit_segments,
    write_model,
)
from tools.data_pipeline.spk_subset import SpkError


def test_chebyshev_grid_discrete_orthogonality() -> None:
    nodes, weights = chebyshev_grid(12)
    assert nodes.shape == (13,) and weights.shape == (13, 13)
    assert np.all(np.abs(nodes) < 1)
    for order in range(13):
        samples = np.cos(order * np.arccos(nodes))[None, :, None]
        values = np.repeat(samples, 3, axis=2)
        coefficients = fit_coefficients(values)
        expected = np.zeros((1, 3, 13))
        expected[:, :, order] = 1
        np.testing.assert_allclose(coefficients, expected, atol=2e-14)


def test_polynomial_evaluation_and_derivative() -> None:
    # p(x)=2+3*T1(x)+4*T2(x)=8*x*x+3*x-2; p'=16*x+3.
    coefficients = np.tile([2.0, 3.0, 4.0], (7, 3, 1))
    x = np.linspace(-1, 1, 7)
    positions, rates = evaluate_coefficients(coefficients, x)
    np.testing.assert_allclose(positions, np.repeat((8 * x * x + 3 * x - 2)[:, None], 3, axis=1))
    np.testing.assert_allclose(rates, np.repeat((16 * x + 3)[:, None], 3, axis=1))


def test_numeric_spk_reader_matches_independent_analytic_record(tmp_path: Path) -> None:
    path = tmp_path / "analytic.bsp"
    kernel(path)
    dates = 2451545.0 + np.array([0.0, 5.0, 10.0, 19.0, 20.0, 30.0, 60.0])
    indices = np.minimum(np.floor((dates - 2451545.0) / 20), 2).astype(int)
    x = ((dates - 2451545.0) - (indices + 0.5) * 20) / 10
    with Kernel(path) as model:
        positions, rates = model.state(10, 0, dates)
        np.testing.assert_allclose(positions[:, 0], 100 + indices + 2 * x + 0.5 * (2 * x * x - 1))
        np.testing.assert_allclose(positions[:, 1], -20 + (2 * x * x - 1))
        np.testing.assert_allclose(positions[:, 2], 10 + indices - 3 * x)
        np.testing.assert_allclose(rates[:, 0], (2 + 2 * x) / 10)
        np.testing.assert_allclose(rates[:, 1], 4 * x / 10)
        np.testing.assert_allclose(rates[:, 2], -0.3)
        earth, velocity = model.state(399, 10, dates)
        # Body 399 is relative to 3; subtraction of 10 cancels all common terms.
        np.testing.assert_allclose(
            earth[:, 0], (399 + 3 - 10) * 10 + indices + 2 * x + 0.5 * (2 * x * x - 1)
        )
        np.testing.assert_allclose(velocity[:, 2], -0.3)
        with pytest.raises(SpkError):
            model.state(10, 0, np.array([2451544.0]))
        with pytest.raises(SpkError):
            model.state(999, 0, dates)
        with pytest.raises(SpkError):
            model.state(10, 0, np.array([float("nan")]))


@pytest.mark.parametrize("change", ["directory", "normalization", "nonfinite", "frame"])
def test_invalid_numeric_kernel_rejected(tmp_path: Path, change: str) -> None:
    path = tmp_path / "bad.bsp"
    data = bytearray(kernel(path))
    if change == "directory":
        struct.pack_into("<d", data, (513 - 1 + 33) * 8, -1)
    if change == "normalization":
        struct.pack_into("<d", data, (513 - 1) * 8, 0)
    if change == "nonfinite":
        struct.pack_into("<d", data, (513 - 1 + 2) * 8, float("nan"))
    if change == "frame":
        struct.pack_into("<i", data, 2072 + 24, 2)
    path.write_bytes(data)
    with pytest.raises(SpkError), Kernel(path):
        pass


def test_split_parent_ephemeris_preserves_the_join(tmp_path: Path) -> None:
    from tools.data_pipeline.spk_subset import make_recipe, materialize

    path = tmp_path / "parent.bsp"
    source = kernel(path)
    paths = []
    for index, (start, stop) in enumerate([(0, 30), (30, 60)]):
        plan = make_recipe(
            path, "https://example.invalid/parent", 2451545.0 + start, 2451545.0 + stop, (10, 399)
        )
        output = tmp_path / f"part-{index}.bsp"
        materialize(
            plan, lambda part: source[part["offset"] : part["offset"] + part["size"]], output
        )
        paths.append(output)
    dates = 2451545.0 + np.array([0.0, 29.0, 30.0, 31.0, 60.0])
    with Ephemeris(tuple(paths)) as pair, Kernel(path) as reference:
        actual = pair.state(399, 10, dates)
        expected = reference.state(399, 10, dates)
        np.testing.assert_array_equal(actual[0], expected[0])
        np.testing.assert_array_equal(actual[1], expected[1])
        with pytest.raises(SpkError):
            pair.state(399, 10, np.array([2451544.0]))


class Oscillator:
    def state(self, target: int, center: int, jd: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        phase = (jd - 2451545.0) * 2 * np.pi / 10
        position = np.column_stack((1000 * np.sin(phase), 1000 * np.cos(phase), phase * 0))
        velocity = np.column_stack(
            (200 * np.pi * np.cos(phase), -200 * np.pi * np.sin(phase), phase * 0)
        )
        return position, velocity


def test_adaptive_fit_preserves_withheld_states_and_interval_coverage() -> None:
    source = Oscillator()
    records = fit_segments(source, 1, 0, 2451545.0, 2451609.0, 64, 0.1, degree=4)
    assert len(records) > 1, "insufficient fits must subdivide, never accept a bad interval"
    assert records[0].start == 2451545.0 and records[-1].stop == 2451609.0
    from itertools import pairwise

    assert all(left.stop == right.start for left, right in pairwise(records))
    maximum = 0.0
    for record in records:
        x = np.linspace(-1, 1, 101)
        dates = record.start + (x + 1) * (record.stop - record.start) / 2
        coefficients = np.repeat(record.coefficients[None, :, :], len(x), axis=0)
        position, _ = evaluate_coefficients(coefficients, x)
        expected, _ = source.state(1, 0, dates)
        maximum = max(maximum, float(np.max(np.linalg.norm(position - expected, axis=1))))
    assert maximum <= 0.1


def model_body() -> dict[int, tuple[int, list[FittedSegment]]]:
    coefficients = np.zeros((3, 19))
    coefficients[:, :3] = [2, 3, 4]
    return {1: (0, [FittedSegment(2451545.0, 2451549.0, coefficients, 0.0)])}


def model_metadata() -> dict[str, object]:
    return {
        "frame": "ICRF",
        "time_scale": "TDB",
        "units": "km",
        "producer": "catoastro contributors",
        "sources": [],
        "degree": 18,
        "record_size": 256,
    }


def test_canonical_model_binary_round_trip_and_derivatives(tmp_path: Path) -> None:
    first = tmp_path / "one.bin"
    second = tmp_path / "two.bin"
    digest = write_model(model_body(), model_metadata(), first)
    assert digest == write_model(model_body(), model_metadata(), second)
    assert first.read_bytes() == second.read_bytes() and first.read_bytes()[:8] == b"CATOEPH1"
    dates = np.linspace(2451545.0, 2451549.0, 9)
    x = (dates - 2451545.0) / 2 - 1
    with Model(first) as model:
        position, rate = model.state(1, 0, dates)
        np.testing.assert_allclose(position[:, 0], 8 * x * x + 3 * x - 2)
        np.testing.assert_allclose(rate[:, 0], (16 * x + 3) / 2)
        with pytest.raises(SpkError):
            model.state(1, 0, np.array([2451544.0]))
        with pytest.raises(SpkError):
            model.state(99, 0, dates)


@pytest.mark.parametrize(
    "change", ["magic", "flags", "body_count", "address", "nan", "frame", "truncated"]
)
def test_malformed_fitted_model_fails_closed(tmp_path: Path, change: str) -> None:
    path = tmp_path / "model.bin"
    write_model(model_body(), model_metadata(), path)
    data = bytearray(path.read_bytes())
    metadata_size = struct.unpack_from("<I", data, 8)[0]
    if change == "magic":
        data[0] = 0
    if change == "flags":
        struct.pack_into("<I", data, 20, 1)
    if change == "body_count":
        struct.pack_into("<I", data, 12, 100000)
    if change == "address":
        struct.pack_into("<I", data, 40 + metadata_size + 8, 9999)
    if change == "nan":
        struct.pack_into("<d", data, len(data) - 256 + 16, float("nan"))
    if change == "frame":
        data = data.replace(b"ICRF", b"ECLP")
    if change == "truncated":
        data = data[:-1]
    path.write_bytes(data)
    with pytest.raises(SpkError), Model(path):
        pass


def test_model_writer_rejects_gaps_missing_centers_and_cycles(tmp_path: Path) -> None:
    body = model_body()
    coefficients = body[1][1][0].coefficients
    bad = [
        {},
        {1: (99, body[1][1])},
        {1: (2, body[1][1]), 2: (1, body[1][1])},
        {
            1: (
                0,
                [
                    FittedSegment(2451545.0, 2451546.0, coefficients, 0),
                    FittedSegment(2451547.0, 2451549.0, coefficients, 0),
                ],
            )
        },
    ]
    for bodies in bad:
        output = tmp_path / "bad.bin"
        with pytest.raises(SpkError):
            write_model(bodies, model_metadata(), output)
        assert not output.exists(), "invalid models must never leave an accepted output"


def test_declared_model_degree_must_match_fixed_format(tmp_path: Path) -> None:
    metadata = model_metadata()
    metadata["degree"] = 19
    with pytest.raises(SpkError):
        write_model(model_body(), metadata, tmp_path / "wrong-degree.bin")
