# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import copy
import hashlib
import json
from pathlib import Path
from typing import Any

import pytest

from cartes.planfit import Kernel, fit_segments, write_model
from cartes.planfit_inputs import materialize_fit
from cartes.spk_subset import SpkError, make_recipe
from tests.test_spk_subset import kernel


def inputs(tmp_path: Path) -> tuple[dict[str, Any], Path, bytes, bytes]:
    parent = tmp_path / "parent.bsp"
    raw = kernel(parent)
    plan = make_recipe(parent, "https://example.invalid/parent.bsp", 2451570.0, 2451580.0, (10,))
    directory = tmp_path / "recipes"
    directory.mkdir()
    child = directory / "parent.json"
    child.write_text(json.dumps(plan))
    metadata = {
        "frame": "ICRF",
        "time_scale": "TDB",
        "units": "km",
        "producer": "catoastro contributors",
        "degree": 18,
        "record_size": 256,
        "algorithm": "catoastro-dct-chebyshev-v1",
        "validation_margin": 0.5,
        "start_jd_tdb": 2451570.0,
        "stop_jd_tdb": 2451580.0,
        "sources": [{"url": plan["source_url"], "sha256": plan["source_sha256"]}],
        "body_settings": [{"target": 10, "center": 0, "max_days": 10, "tolerance_km": 0.01}],
    }
    with Kernel(parent) as source:
        records = fit_segments(source, 10, 0, 2451570.0, 2451580.0, 10, 0.01)
    reference = tmp_path / "reference.bin"
    digest = write_model({10: (0, records)}, metadata, reference)
    manifest = {
        "schema_version": 1,
        "source_url": "https://example.invalid/",
        "parents": [
            {
                "recipe": "parent.json",
                "recipe_sha256": hashlib.sha256(child.read_bytes()).hexdigest(),
            }
        ],
        "metadata": metadata,
        "sha256": digest,
    }
    return manifest, directory, raw, reference.read_bytes()


def test_full_recipe_materializes_exact_reproducible_model(tmp_path: Path) -> None:
    manifest, directory, raw, reference = inputs(tmp_path)
    requests: list[str] = []

    def loader(url: str, total: int, cache: Path) -> Any:
        requests.append(url)
        assert total == len(raw)
        return lambda part: raw[part["offset"] : part["offset"] + part["size"]]

    output = tmp_path / "model.bin"
    assert (
        materialize_fit(manifest, directory, tmp_path / "cache", output, loader_factory=loader)
        == manifest["sha256"]
    )
    assert output.read_bytes() == reference and requests == ["https://example.invalid/parent.bsp"]


@pytest.mark.parametrize(
    "change",
    [
        "unsafe_path",
        "recipe_hash",
        "bool_version",
        "algorithm",
        "source_identity",
        "cycle",
        "unknown",
    ],
)
def test_bad_fit_recipe_fails_before_network(tmp_path: Path, change: str) -> None:
    original, directory, _, _ = inputs(tmp_path)
    manifest = copy.deepcopy(original)
    if change == "unsafe_path":
        manifest["parents"][0]["recipe"] = "../parent.json"
    if change == "recipe_hash":
        manifest["parents"][0]["recipe_sha256"] = "0" * 64
    if change == "bool_version":
        manifest["schema_version"] = True
    if change == "algorithm":
        manifest["metadata"]["algorithm"] = "unknown"
    if change == "source_identity":
        manifest["metadata"]["sources"][0]["sha256"] = "0" * 64
    if change == "cycle":
        manifest["metadata"]["body_settings"][0]["center"] = 10
    if change == "unknown":
        manifest["unparsed"] = 1

    def no_network(*args: Any) -> Any:
        raise AssertionError("invalid configuration must fail before download")

    output = tmp_path / "bad.bin"
    with pytest.raises(SpkError):
        materialize_fit(manifest, directory, tmp_path / "cache", output, loader_factory=no_network)
    assert not output.exists()


def test_bad_output_hash_never_replaces_prior_model(tmp_path: Path) -> None:
    manifest, directory, raw, reference = inputs(tmp_path)
    manifest["sha256"] = "0" * 64
    output = tmp_path / "model.bin"
    output.write_bytes(reference)

    def loader(*args: Any) -> Any:
        return lambda part: raw[part["offset"] : part["offset"] + part["size"]]

    with pytest.raises(SpkError, match="output hash"):
        materialize_fit(manifest, directory, tmp_path / "cache", output, loader_factory=loader)
    assert output.read_bytes() == reference
    assert not list(tmp_path.glob("*.partial")), (
        "failed generation must clean its temporary outputs"
    )


def test_locked_fit_format_fetches_exact_model(tmp_path: Path) -> None:
    from unittest.mock import patch

    from cartes.fetch import fetch_archives
    from cartes.locks import Archive
    from tests.test_spk_download import Response

    manifest, directory, raw, reference = inputs(tmp_path)
    tree = tmp_path / "trees"
    recipes = tree / "skychart/data"
    recipes.mkdir(parents=True)
    (recipes / "parent.json").write_bytes((directory / "parent.json").read_bytes())
    path = recipes / "fit.json"
    path.write_text(json.dumps(manifest))
    archive = Archive(
        "fit",
        "https://example.invalid/",
        "1",
        manifest["sha256"],
        "skychart/tools/data/jpleph/model.bin",
        "planfit",
        "skychart/data/fit.json",
        hashlib.sha256(path.read_bytes()).hexdigest(),
    )

    def urlopen(request: Any, **kwargs: Any) -> Response:
        first, last = map(int, request.get_header("Range")[6:].split("-"))
        return Response(raw[first : last + 1], f"bytes {first}-{last}/{len(raw)}")

    with patch("urllib.request.urlopen", side_effect=urlopen):
        assert fetch_archives((archive,), tmp_path / "cache", tree) == {"fit": manifest["sha256"]}
    assert (tree / archive.extract_to).read_bytes() == reference


def test_lock_schema_requires_recipe_for_fitted_models(repo_root: Path) -> None:
    from cartes.errors import ConfigError
    from cartes.schemas import validate

    document = json.loads((repo_root / "upstream.lock.json").read_text())
    archive = {
        "name": "fit-model",
        "url": "https://example.invalid/",
        "version": "1",
        "sha256": "a" * 64,
        "license": "LicenseRef-NAIF-Kernels",
        "extract_to": "skychart/data/model.bin",
        "format": "planfit",
        "recipe": "skychart/data/fit.json",
        "recipe_sha256": "b" * 64,
    }
    document["archives"].append(archive)
    validate("upstream", document, repo_root, label="fit lock")
    del archive["recipe_sha256"]
    with pytest.raises(ConfigError):
        validate("upstream", document, repo_root, label="fit lock")
