# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
from dataclasses import asdict
from pathlib import Path
from typing import Any

from tools.data_pipeline.free_stars import GAIA_FIELDS, Star


def inputs(root: Path) -> dict[str, Any]:
    folder = root / "data/stars"
    folder.mkdir(parents=True)
    (root / "data/sources").mkdir()
    gaia = root / "data/sources/gaia-dr3-g8.csv"
    gaia.write_text(",".join(GAIA_FIELDS) + "\n1234567890123456789,10,20,2016,0,0,,5,,\n")
    bright = folder / "bright-facts.json"
    star = Star("bsc5", "20", 20, 30, 2000, 0, 0, 4, "V", name="own synthetic star")
    bright.write_text(
        json.dumps({"schema_version": 1, "source_input_sha256": "a" * 64, "stars": [asdict(star)]})
    )
    identifiers = folder / "identifiers.tsv"
    identifiers.write_text(
        "FREE_STAR_IDENTIFIERS_V1\nHR10\tgaia-dr3\t1234567890123456789\nHR20\tbsc5\t20\n"
    )
    readme = folder / "README.txt"
    readme.write_text("Owned synthetic fixture credits.\n")

    def pin(path: Path) -> dict[str, Any]:
        return {
            "path": str(path.relative_to(root)),
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "size": path.stat().st_size,
        }

    selection = folder / "selection.json"
    selection.write_text(
        json.dumps(
            {
                "schema_version": 1,
                "required_hr_endpoints": 2,
                "aliases": 2,
                "unavailable_optional_hr": [],
                "selected_bsc_hr": [20],
                "selection_exports_full_bsc": False,
                "gaia_input_sha256": pin(gaia)["sha256"],
                "selected_facts_sha256": pin(bright)["sha256"],
                "identifiers_sha256": pin(identifiers)["sha256"],
            }
        )
    )
    constellation = []
    for name in ("IAU_ConstL.cln", "DefaultConstL.cln"):
        path = root / "tools/data/constellation" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("; owned synthetic connection\nAND 10 20\n")
        constellation.append(pin(path))
    doc = {
        "schema_version": 1,
        "gaia": {**pin(gaia), "rows": 1, "epoch": 2016, "band": "G", "maximum_magnitude": 8},
        "bright": {
            **pin(bright),
            "rows": 1,
            "epoch": 2000,
            "band": "V",
            "maximum_magnitude": 6.5,
            "source_input_sha256": "a" * 64,
            "approved_hr": [20],
        },
        "identifiers": {**pin(identifiers), "rows": 2, "required_constellation_endpoints": 2},
        "selection": pin(selection),
        "readme": pin(readme),
        "constellation_inputs": constellation,
    }
    (folder / "default-inputs.json").write_text(json.dumps(doc))
    return doc
