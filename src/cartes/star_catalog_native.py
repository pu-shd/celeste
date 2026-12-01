"""Require complete free-star native evidence exported by the isolated build."""

from __future__ import annotations

import json
import math
from pathlib import Path
from typing import TYPE_CHECKING, Any

from cartes.errors import IntegrityError

if TYPE_CHECKING:
    from cartes.build import BuildPaths
    from cartes.executor import Executor
    from cartes.runner import Runner

RELATIVE = "native-tests/stars/report.json"
INPUT_SHA256 = "0268586003d40da722ff05b8ff10c50edaf768d751c5b4d0b51ed05d5be0f4a1"
RECIPE_SHA256 = "1681874a79be100b514554bc3ec1ee505f9b75d6002002306c48d003476f8eef"
APPLICATION = [
    "PASS: 4 free-star configuration vectors",
    "PASS: 2 complete reviewed constellation loaders; segments=1432 endpoints=2864 mixed=238",
    "PASS: actual named-HR application lookup",
]


def collect(runner: Runner, guest: Executor, paths: BuildPaths) -> None:
    destination = paths.prefix.parent / Path(RELATIVE).parent
    runner.run(guest.command(["/bin/mkdir", "-p", str(destination)]))
    for name in ("report.json", "application-vectors.txt"):
        source = paths.src / "build/free-stars" / name
        runner.run(guest.command(["/bin/test", "-f", str(source)]))
        runner.run(guest.command(["/bin/cp", str(source), str(destination / name)]))
        runner.run(guest.command(["/bin/chmod", "0444", str(destination / name)]))


def _text(root: Path, name: str) -> str:
    path = root / name
    if (
        root.is_symlink()
        or path.is_symlink()
        or not path.is_file()
        or not 0 < path.stat().st_size < 65536
    ):
        raise IntegrityError("missing or unsafe native free-star evidence: " + name)
    return path.read_text(encoding="ascii")


def validate_export(root: Path) -> dict[str, Any]:
    try:
        doc = json.loads(_text(root, "report.json"))
        expected = {
            "result": "pass",
            "files": 107,
            "identifier_records": 2853,
            "required_constellation_endpoints": 672,
            "input_manifest_sha256": INPUT_SHA256,
            "recipe_sha256": RECIPE_SHA256,
        }
        if not isinstance(doc, dict) or set(doc) != set(expected) | {"gaia", "bright"}:
            raise ValueError("unparsed free-star report schema")
        for key, value in expected.items():
            if type(doc[key]) is not type(value) or doc[key] != value:
                raise ValueError("incomplete or changed free-star evidence: " + key)
        limits = {
            "max_position_error_deg": 0.5 / 3600000 + 5.1e-10,
            "max_encoded_position_error_deg": 1e-8,
            "max_magnitude_error": 0.00101,
            "max_motion_error_arcsec_year": 1e-6,
            "max_parallax_error_arcsec": 1e-6,
        }
        for name, source, count, epoch, band in [
            ("gaia", "gaia-dr3", 62723, 2016, "G"),
            ("bright", "bsc5", 70, 2000, "V"),
        ]:
            record = doc[name]
            if not isinstance(record, dict) or set(record) != {
                "result",
                "records",
                "source",
                "epoch",
                "band",
            } | set(limits):
                raise ValueError("unparsed native star observation summary")
            if (
                record["result"] != "pass"
                or type(record["records"]) is not int
                or record["records"] != count
                or record["source"] != source
                or type(record["epoch"]) not in {int, float}
                or record["epoch"] != epoch
                or record["band"] != band
            ):
                raise ValueError("native star source, epoch, band or count differs")
            for key, limit in limits.items():
                value = record[key]
                if (
                    type(value) not in {int, float}
                    or not math.isfinite(value)
                    or not 0 <= value <= limit
                ):
                    raise ValueError(
                        "native star numeric evidence exceeds the format bound: " + key
                    )
        if _text(root, "application-vectors.txt").splitlines() != APPLICATION:
            raise ValueError("native application catalog vectors missing or incomplete")
    except (OSError, ValueError, KeyError, TypeError) as error:
        raise IntegrityError("invalid native free-star evidence: " + str(error)) from error
    return {
        "result": "pass",
        "records": 62793,
        "files": 107,
        "identifiers": 2853,
        "required_endpoints": 672,
        "segments": 1432,
        "mixed_epoch_segments": 238,
        "input_manifest_sha256": INPUT_SHA256,
        "recipe_sha256": RECIPE_SHA256,
    }
