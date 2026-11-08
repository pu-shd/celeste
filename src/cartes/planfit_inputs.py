# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Reproducible model generation from pinned numeric recipes, never fetched code."""

from __future__ import annotations

import hashlib
import json
import os
import re
import tempfile
from collections.abc import Callable
from pathlib import Path
from typing import Any

from .planfit import (
    Ephemeris,
    FittedSegment,
    _model_graph,
    _model_metadata,
    fit_segments,
    write_model,
)
from .spk_download import range_loader
from .spk_subset import _int, _real, _require, _sha, _url, materialize

RangeFactory = Callable[[str, int, Path], Callable[[dict[str, Any]], bytes]]


def materialize_fit(
    manifest: dict[str, Any],
    recipe_dir: Path,
    cache: Path,
    dest: Path,
    *,
    loader_factory: RangeFactory = range_loader,
) -> str:
    """Check all configuration before network, verify inputs, fit, then verify output."""
    _require(
        isinstance(manifest, dict)
        and set(manifest) == {"schema_version", "source_url", "parents", "metadata", "sha256"},
        "invalid fitted-model recipe fields",
    )
    _require(
        type(manifest["schema_version"]) is int and manifest["schema_version"] == 1,
        "unknown fitted-model recipe version",
    )
    base_url = _url(manifest["source_url"])
    expected = _sha(manifest["sha256"])
    metadata = manifest["metadata"]
    _model_metadata(metadata)
    _require(
        metadata.get("algorithm") == "catoastro-dct-chebyshev-v1"
        and metadata.get("validation_margin") == 0.5,
        "unknown fitted-model algorithm",
    )
    start = _real(metadata.get("start_jd_tdb"), "fit start")
    stop = _real(metadata.get("stop_jd_tdb"), "fit stop")
    _require(start < stop and stop - start <= 3_000_000, "invalid/excessive fitted-model span")
    settings = metadata.get("body_settings")
    _require(
        isinstance(settings, list) and 1 <= len(settings) <= 64, "bounded body settings required"
    )
    graph: dict[int, tuple[int, int, int]] = {}
    parsed: list[tuple[int, int, float, float]] = []
    for body in settings:
        _require(
            isinstance(body, dict)
            and set(body) == {"target", "center", "max_days", "tolerance_km"},
            "invalid body fit settings",
        )
        target, center = _int(body["target"], "fit target", 1), _int(body["center"], "fit center")
        days, tolerance = (
            _real(body["max_days"], "fit interval"),
            _real(body["tolerance_km"], "fit budget"),
        )
        _require(
            0 < days <= 8192 and 0 < tolerance <= 1_000_000 and target not in graph,
            "invalid fit interval/budget/body identity",
        )
        graph[target] = (center, 0, 1)
        parsed.append((target, center, days, tolerance))
    _model_graph(graph)
    parents = manifest["parents"]
    _require(
        isinstance(parents, list) and 1 <= len(parents) <= 8, "bounded parent recipes required"
    )
    checked_parents: list[dict[str, Any]] = []
    identities = []
    seen: set[str] = set()
    for parent in parents:
        _require(
            isinstance(parent, dict) and set(parent) == {"recipe", "recipe_sha256"},
            "invalid parent recipe reference",
        )
        name = parent["recipe"]
        _require(
            isinstance(name, str)
            and re.fullmatch(r"[A-Za-z0-9_-]+\.json", name) is not None
            and name not in seen,
            "unsafe or repeated parent recipe path",
        )
        seen.add(name)
        path = recipe_dir / name
        _require(
            recipe_dir.resolve() in path.resolve().parents and path.is_file(),
            "parent recipe missing/escapes directory",
        )
        data = path.read_bytes()
        _require(
            hashlib.sha256(data).hexdigest() == _sha(parent["recipe_sha256"]),
            "parent recipe hash mismatch",
        )
        plan = json.loads(data)
        _require(
            isinstance(plan, dict)
            and isinstance(plan.get("source_url"), str)
            and plan["source_url"].startswith(base_url),
            "parent URL differs from declared source",
        )
        identities.append({"url": plan["source_url"], "sha256": plan.get("source_sha256")})
        checked_parents.append(plan)
    _require(metadata.get("sources") == identities, "parent scientific source identity mismatch")
    # Validate each SPK recipe, including its index/range bounds, before any network access.
    from .spk_subset import _recipe

    for plan in checked_parents:
        _recipe(plan)
    cache.mkdir(parents=True, exist_ok=True)
    paths = []
    for plan in checked_parents:
        output = cache / (plan["sha256"] + ".bsp")
        materialize(
            plan, loader_factory(plan["source_url"], plan["source_size"], cache / "ranges"), output
        )
        paths.append(output)
    bodies: dict[int, tuple[int, list[FittedSegment]]] = {}
    with Ephemeris(tuple(paths)) as source:
        for target, center, days, tolerance in parsed:
            bodies[target] = (
                center,
                fit_segments(source, target, center, start, stop, days, tolerance),
            )
    dest.parent.mkdir(parents=True, exist_ok=True)
    descriptor, name = tempfile.mkstemp(dir=dest.parent, prefix=dest.name + ".", suffix=".partial")
    os.close(descriptor)
    temporary = Path(name)
    try:
        actual = write_model(bodies, metadata, temporary)
        _require(actual == expected, "fitted output hash mismatch")
        temporary.replace(dest)
        return actual
    finally:
        temporary.unlink(missing_ok=True)
