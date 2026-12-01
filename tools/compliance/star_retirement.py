# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Require exact scientific-input retirements and their free replacements."""

from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
from typing import Any

from tools.data_pipeline.default_stars import read_inputs, read_recipe

RETIREMENT_SHA256 = "79f2ef1145b0962088c1f60ee16b5e631ad1936057bc307463c267f0bad86c10"
CONSTELLATION_SHA256 = "8e44311a6b6a3815f6a50781cf42ddba09ed57edf00f58b5e8959f7d0672d876"
COORDINATE_PATH = "tools/data/constellation/DefaultConstLCoord.cln"


def check(root: Path) -> dict[str, Any]:
    errors = []
    try:
        raw = (root / "data/stars/retired-inputs.json").read_bytes()
        if hashlib.sha256(raw).hexdigest() != RETIREMENT_SHA256:
            raise ValueError("reviewed star retirement identities changed")
        doc = json.loads(raw)
        frozen = (root / "tests/constellations/retirement.json").read_bytes()
        if (
            hashlib.sha256(frozen).hexdigest() != CONSTELLATION_SHA256
            or doc["frozen_constellation_vectors_sha256"] != CONSTELLATION_SHA256
        ):
            raise ValueError("original constellation oracle changed")
        original = json.loads(frozen)
        retired = {row["path"]: row for row in doc["files"]}
        if (
            doc["schema_version"] != 1
            or doc["issue"] != 117
            or len(retired) != len(doc["files"])
            or len(retired) != 60
        ):
            raise ValueError("incomplete star retirement manifest")
        retained = {row["path"]: row for row in original["retained"]}
        if {key: retired[COORDINATE_PATH][key] for key in ("path", "size", "sha256")} != retained[
            COORDINATE_PATH
        ]:
            raise ValueError("coordinate retirement differs from the original recorded identity")
        installed_replacements = json.loads(
            (root / "docs/provenance/rights-review-ledger.json").read_text()
        )["installed_data_replacements"]
        for name, row in retained.items():
            if name == COORDINATE_PATH:
                continue
            path = root / name
            replacement = installed_replacements[name.removeprefix("tools/")]
            if replacement["before"] != {key: row[key] for key in ("size", "sha256")}:
                errors.append("historical HR connection file identity changed: " + name)
            if (
                path.is_symlink()
                or not path.is_file()
                or path.stat().st_size != replacement["after"]["size"]
                or hashlib.sha256(path.read_bytes()).hexdigest() != replacement["after"]["sha256"]
            ):
                errors.append("retained HR connection file changed: " + name)
        for name in retired:
            path = root / name
            if path.exists() or path.is_symlink():
                errors.append("retired star input present: " + name)
        installed = set((root / "tools/cat.lst").read_text().splitlines()) | set(
            (root / "tools/data.lst").read_text().splitlines()
        )
        manifest = json.loads((root / "data/PROVENANCE.json").read_text())
        pending = json.loads((root / "data/known-pending.json").read_text())
        for name in retired:
            relative = name.removeprefix("tools/")
            if (
                relative in installed
                or relative in pending
                or any(row["path"] == relative for row in manifest["files"])
            ):
                errors.append("retired star input remains in an installation manifest: " + name)
        signatures = {(row["size"], row["sha256"]) for row in retired.values()}
        sizes = {size for size, digest in signatures}
        for directory, folders, files in os.walk(root, followlinks=False):
            folders[:] = [
                name
                for name in folders
                if name
                not in {
                    ".git",
                    ".venv",
                    "build",
                    "__pycache__",
                    ".pytest_cache",
                    ".mypy_cache",
                    ".ruff_cache",
                }
            ]
            for filename in files:
                path = Path(directory) / filename
                if path.is_symlink() or not path.is_file() or path.stat().st_size not in sizes:
                    continue
                if (
                    path.stat().st_size,
                    hashlib.sha256(path.read_bytes()).hexdigest(),
                ) in signatures:
                    errors.append(
                        "retired payload duplicated in source tree: " + str(path.relative_to(root))
                    )
        bundle = read_inputs(root)
        recipe = read_recipe(root, bundle)
        if (len(bundle.gaia), len(bundle.bright), len(bundle.required_hr), len(recipe)) != (
            62723,
            70,
            672,
            107,
        ):
            raise ValueError("free replacement is not the reviewed complete input selection")
    except (OSError, ValueError, KeyError, TypeError) as error:
        errors.append(str(error))
    return {
        "result": "fail" if errors else "pass",
        "retired_files": 60,
        "retained_connection_files": 2,
        "required_endpoints": 672,
        "replacement_files": 107,
        "errors": errors,
    }
