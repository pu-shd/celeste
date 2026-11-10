# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Prepare pinned observations for Catgen without executing native code."""

from __future__ import annotations

import hashlib
import json
import re
from dataclasses import dataclass
from pathlib import Path, PurePosixPath
from typing import Any

from tools.data_pipeline.free_stars import Star, read_gaia_csv
from tools.data_pipeline.selected_bright_facts import _unique, read_selected_facts
from tools.data_pipeline.star_catalog_format import encode_catalog


def _json(path: Path) -> dict[str, Any]:
    value = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=_unique)
    if not isinstance(value, dict):
        raise ValueError("input manifest must be an object")
    return value


def _integer(value: object, lower: int, upper: int) -> int:
    if type(value) is not int or not lower <= value <= upper:
        raise ValueError("invalid input count or identifier")
    return value


def _safe(root: Path, name: object) -> Path:
    if not isinstance(name, str):
        raise ValueError("input path must be relative")
    parts = PurePosixPath(name).parts
    if (
        not parts
        or name != PurePosixPath(name).as_posix()
        or PurePosixPath(name).is_absolute()
        or any(part in {".", ".."} for part in parts)
    ):
        raise ValueError("unsafe input path")
    current = root
    for part in parts:
        current = current / part
        if current.is_symlink():
            raise ValueError("input paths must not traverse symbolic links")
    return current


def _pinned(root: Path, spec: dict[str, Any]) -> Path:
    path = _safe(root, spec.get("path"))
    if not str(spec["path"]).startswith(
        ("data/stars/", "data/sources/", "tools/data/constellation/")
    ):
        raise ValueError("input is outside the scientific input directories")
    size = _integer(spec.get("size"), 1, 20000000)
    digest = spec.get("sha256")
    if not isinstance(digest, str) or re.fullmatch(r"[0-9a-f]{64}", digest) is None:
        raise ValueError("invalid input digest")
    if (
        not path.is_file()
        or path.stat().st_size != size
        or hashlib.sha256(path.read_bytes()).hexdigest() != digest
    ):
        raise ValueError("scientific input differs from its recorded pin")
    return path


@dataclass(frozen=True)
class InputBundle:
    gaia: list[Star]
    bright: list[Star]
    identifiers: dict[int, tuple[str, str]]
    required_hr: frozenset[int]
    identifier_path: Path
    readme_path: Path
    manifest_sha256: str


def read_inputs(root: Path) -> InputBundle:
    root = root.resolve()
    manifest = _safe(root, "data/stars/default-inputs.json")
    if not manifest.is_file() or manifest.stat().st_size > 100000:
        raise ValueError("missing or oversized scientific input manifest")
    doc = _json(manifest)
    if (
        set(doc)
        != {
            "schema_version",
            "gaia",
            "bright",
            "identifiers",
            "selection",
            "readme",
            "constellation_inputs",
        }
        or type(doc["schema_version"]) is not int
        or doc["schema_version"] != 1
    ):
        raise ValueError("unknown scientific input manifest schema")
    for key in ("gaia", "bright", "identifiers", "selection", "readme"):
        if not isinstance(doc[key], dict):
            raise ValueError("invalid scientific input specification")
    gs, bs, ids = doc["gaia"], doc["bright"], doc["identifiers"]
    if (
        gs.get("epoch") != 2016
        or gs.get("band") != "G"
        or gs.get("maximum_magnitude") != 8
        or bs.get("epoch") != 2000
        or bs.get("band") != "V"
        or bs.get("maximum_magnitude") != 6.5
    ):
        raise ValueError("source epoch, band or magnitude limit changed")
    gaia = read_gaia_csv(_pinned(root, gs))
    approved = bs.get("approved_hr")
    if not isinstance(approved, list) or len(approved) != len(set(approved)):
        raise ValueError("invalid selected bright-star identities")
    approved_ids = {_integer(value, 1, 9110) for value in approved}
    bright = read_selected_facts(
        _pinned(root, bs),
        approved_ids=approved_ids,
        source_sha256=bs.get("source_input_sha256", ""),
    )
    if len(gaia) != _integer(gs.get("rows"), 1, 100000) or len(bright) != _integer(
        bs.get("rows"), 1, 70
    ):
        raise ValueError("source record count differs from its pin")
    identifier_path = _pinned(root, ids)
    lines = identifier_path.read_text(encoding="ascii").splitlines()
    if not lines or lines[0] != "FREE_STAR_IDENTIFIERS_V1" or len(lines) > 10001:
        raise ValueError("unknown identifier map format")
    gaia_ids = {star.identifier for star in gaia}
    identifiers: dict[int, tuple[str, str]] = {}
    for line in lines[1:]:
        fields = line.split("\t")
        if len(fields) != 3 or re.fullmatch(r"HR[1-9][0-9]{0,3}", fields[0]) is None:
            raise ValueError("invalid identifier map row")
        hr = _integer(int(fields[0][2:]), 1, 9110)
        source, identifier = fields[1:]
        if hr in identifiers or not (
            (source == "gaia-dr3" and identifier in gaia_ids)
            or (source == "bsc5" and hr in approved_ids and identifier == str(hr))
        ):
            raise ValueError("unresolved, duplicate or unapproved star identifier")
        identifiers[hr] = source, identifier
    if len(identifiers) != _integer(ids.get("rows"), 1, 10000):
        raise ValueError("identifier map count differs from its pin")
    constellations = doc["constellation_inputs"]
    if not isinstance(constellations, list) or len(constellations) != 2:
        raise ValueError("both retained constellation inputs are required")
    required: set[int] = set()
    names: set[str] = set()
    for spec in constellations:
        if not isinstance(spec, dict):
            raise ValueError("invalid constellation input")
        path = _pinned(root, spec)
        names.add(path.name)
        for line in path.read_text(encoding="latin-1").splitlines():
            if not line.strip() or line.lstrip().startswith((";", "#")):
                continue
            fields = line.split()
            if len(fields) != 3:
                raise ValueError("unparsed constellation connection")
            for value in fields[1:]:
                if re.fullmatch(r"[1-9][0-9]{0,3}", value) is None:
                    raise ValueError("invalid constellation HR endpoint")
                required.add(_integer(int(value), 1, 9110))
    if (
        names != {"IAU_ConstL.cln", "DefaultConstL.cln"}
        or len(required) != _integer(ids.get("required_constellation_endpoints"), 1, 9110)
        or not required <= identifiers.keys()
    ):
        raise ValueError("retained constellation endpoints are not completely resolved")
    selection = _json(_pinned(root, doc["selection"]))
    expected = {
        "schema_version": 1,
        "required_hr_endpoints": len(required),
        "aliases": len(identifiers),
        "selected_bsc_hr": sorted(approved_ids),
        "selection_exports_full_bsc": False,
        "gaia_input_sha256": gs["sha256"],
        "selected_facts_sha256": bs["sha256"],
        "identifiers_sha256": ids["sha256"],
    }
    if any(
        type(selection.get(key)) is not type(value) or selection.get(key) != value
        for key, value in expected.items()
    ):
        raise ValueError("selection evidence differs from the pinned inputs")
    unavailable = selection.get("unavailable_optional_hr")
    if (
        not isinstance(unavailable, list)
        or any(type(hr) is not int or not 1 <= hr <= 9110 for hr in unavailable)
        or len(unavailable) != len(set(unavailable))
        or set(unavailable) & identifiers.keys()
    ):
        raise ValueError("invalid unavailable identifier evidence")
    return InputBundle(
        gaia,
        bright,
        identifiers,
        frozenset(required),
        identifier_path,
        _pinned(root, doc["readme"]),
        hashlib.sha256(manifest.read_bytes()).hexdigest(),
    )


def prepare(root: Path, destination: Path) -> dict[str, Any]:
    root = root.resolve()
    try:
        relative = destination.absolute().relative_to(root)
    except ValueError as exc:
        raise ValueError("converter output must stay inside the project build directory") from exc
    if not relative.parts or relative.parts[0] != "build":
        raise ValueError("converter output must stay inside the project build directory")
    destination = _safe(root, relative.as_posix())
    if destination.exists():
        raise ValueError("converter staging directory already exists")
    bundle = read_inputs(root)
    catalogs = [
        ("gaia", bundle.gaia, "star", "Gaia DR3 G to8", "gaia-default"),
        ("bright", bundle.bright, "Brgt", "BSC5 missing naked-eye stars", "bright-stars"),
    ]
    encoded = [
        (
            stem,
            folder,
            encode_catalog(
                stars, name=name, title=title, input_name=stem + ".txt", output_name=folder
            ),
        )
        for stem, stars, name, title, folder in catalogs
    ]
    destination.mkdir(parents=True)
    for stem, folder, catalog in encoded:
        (destination / (stem + ".prj")).write_text(catalog.project, encoding="ascii")
        (destination / (stem + ".txt")).write_text(catalog.rows, encoding="ascii")
        output = destination / folder
        output.mkdir()
        (output / "README.txt").write_bytes(bundle.readme_path.read_bytes())
    (destination / "gaia-default/identifiers.tsv").write_bytes(bundle.identifier_path.read_bytes())
    return {
        "result": "pass",
        "gaia_records": len(bundle.gaia),
        "bright_records": len(bundle.bright),
        "identifier_records": len(bundle.identifiers),
        "required_endpoints": len(bundle.required_hr),
        "input_manifest_sha256": bundle.manifest_sha256,
    }


def read_recipe(root: Path, bundle: InputBundle | None = None) -> dict[str, dict[str, Any]]:
    bundle = bundle or read_inputs(root)
    path = _safe(root, "data/stars/catalogs.json")
    if not path.is_file() or path.stat().st_size > 100000:
        raise ValueError("missing or oversized generated catalog recipe")
    doc = _json(path)
    if (
        set(doc)
        != {
            "schema_version",
            "pipeline",
            "input_manifest",
            "input_manifest_sha256",
            "gaia_records",
            "bright_records",
            "identifier_records",
            "files",
        }
        or type(doc["schema_version"]) is not int
        or doc["schema_version"] != 1
    ):
        raise ValueError("unknown generated catalog recipe schema")
    if (
        doc["pipeline"] != "tools/data_pipeline/default_stars.py"
        or doc["input_manifest"] != "data/stars/default-inputs.json"
        or doc["input_manifest_sha256"] != bundle.manifest_sha256
    ):
        raise ValueError("generated recipe refers to changed input or pipeline")
    for key, expected in (
        ("gaia_records", len(bundle.gaia)),
        ("bright_records", len(bundle.bright)),
        ("identifier_records", len(bundle.identifiers)),
    ):
        if type(doc[key]) is not int or doc[key] != expected:
            raise ValueError("generated recipe record counts differ")
    expected_paths = {}
    for folder, stem, license_id in (
        ("gaia-default", "star", "CC-BY-SA-3.0-IGO"),
        ("bright-stars", "brgt", "LicenseRef-BSC5-Limited-Facts"),
    ):
        for suffix in [".hdr", ".ixr", *[f"{i:02}.dat" for i in range(1, 51)]]:
            expected_paths[f"cat/{folder}/{stem}{suffix}"] = license_id
        expected_paths[f"cat/{folder}/README.txt"] = "GPL-3.0-or-later"
    expected_paths["cat/gaia-default/identifiers.tsv"] = "GPL-3.0-or-later"
    rows = doc["files"]
    if not isinstance(rows, list) or len(rows) != len(expected_paths):
        raise ValueError("generated recipe must enumerate exactly107 files")
    records = {}
    for row in rows:
        if not isinstance(row, dict) or set(row) not in (
            {"path", "size", "sha256", "license"},
            {"path", "size", "sha256", "license", "copy_input"},
        ):
            raise ValueError("unparsed generated file record")
        name = row["path"]
        if (
            not isinstance(name, str)
            or name not in expected_paths
            or name in records
            or row["license"] != expected_paths[name]
        ):
            raise ValueError("unexpected, duplicate or incorrectly licensed generated file")
        _integer(row["size"], 0, 20000000)
        if (
            not isinstance(row["sha256"], str)
            or re.fullmatch(r"[0-9a-f]{64}", row["sha256"]) is None
        ):
            raise ValueError("invalid generated file digest")
        copied = (
            "readme"
            if name.endswith("README.txt")
            else "identifiers"
            if name.endswith("identifiers.tsv")
            else None
        )
        if row.get("copy_input") != copied:
            raise ValueError("generated recipe changed a verbatim source copy")
        if copied is not None:
            source = bundle.readme_path if copied == "readme" else bundle.identifier_path
            if (
                row["size"] != source.stat().st_size
                or row["sha256"] != hashlib.sha256(source.read_bytes()).hexdigest()
            ):
                raise ValueError("generated source copy differs from its pin")
        records[name] = row
    if set(records) != set(expected_paths):
        raise ValueError("generated recipe omits required files")
    return records


def verify_outputs(
    root: Path, destination: Path, gaia_report: Path, bright_report: Path, lookup_report: Path
) -> dict[str, Any]:
    from tools.data_pipeline.star_catalog_evidence import validate_native_records

    bundle = read_inputs(root)
    records = read_recipe(root, bundle)
    for folder in ("gaia-default", "bright-stars"):
        directory = destination / folder
        if directory.is_symlink() or not directory.is_dir():
            raise ValueError("missing or linked generated output directory")
        actual = set()
        for path in directory.iterdir():
            name = "cat/" + folder + "/" + path.name
            if path.is_symlink() or not path.is_file() or path.stat().st_mode & 0o111:
                raise ValueError("generated outputs must be regular non-executable files")
            actual.add(name)
            row = records.get(name)
            if (
                row is None
                or path.stat().st_size != row["size"]
                or hashlib.sha256(path.read_bytes()).hexdigest() != row["sha256"]
            ):
                raise ValueError("generated catalog differs from its recorded output")
        if actual != {name for name in records if name.startswith("cat/" + folder + "/")}:
            raise ValueError("generated catalog has missing or unexpected files")
    for path in (gaia_report, bright_report, lookup_report):
        if path.is_symlink() or not path.is_file() or not 0 < path.stat().st_size <= 30000000:
            raise ValueError("missing or unsafe native catalog report")
    gaia = validate_native_records(gaia_report.read_text(encoding="ascii"), bundle.gaia)
    bright = validate_native_records(bright_report.read_text(encoding="ascii"), bundle.bright)
    expected_lookup = [
        f"PASS: native free-star HR lookups={len(bundle.identifiers)}",
        "PASS: 3 separate endpoint epoch vectors",
        "PASS: 5 unknown-observation flag vectors",
        "PASS: 6 rejected identifier metadata fixtures",
    ]
    if lookup_report.read_text(encoding="ascii").splitlines() != expected_lookup:
        raise ValueError("native identifier, epoch or unknown-observation checks incomplete")
    return {
        "result": "pass",
        "files": len(records),
        "gaia": gaia,
        "bright": bright,
        "identifier_records": len(bundle.identifiers),
        "required_constellation_endpoints": len(bundle.required_hr),
        "input_manifest_sha256": bundle.manifest_sha256,
        "recipe_sha256": hashlib.sha256(
            (root / "data/stars/catalogs.json").read_bytes()
        ).hexdigest(),
    }


def install_generated(
    root: Path, destination: Path, gaia_report: Path, bright_report: Path, lookup_report: Path
) -> dict[str, Any]:
    import shutil
    import tempfile

    result = verify_outputs(root, destination, gaia_report, bright_report, lookup_report)
    records = read_recipe(root)
    parent = _safe(root, "tools/cat")
    folders = ("gaia-default", "bright-stars")
    for folder in folders:
        target = _safe(root, "tools/cat/" + folder)
        if target.exists():
            expected = {
                Path(name).name: row
                for name, row in records.items()
                if name.startswith("cat/" + folder + "/")
            }
            if not target.is_dir() or {path.name for path in target.iterdir()} != set(expected):
                raise ValueError(
                    "existing catalog installation is not the recorded generated catalog"
                )
            for name, row in expected.items():
                path = target / name
                if (
                    path.is_symlink()
                    or not path.is_file()
                    or path.stat().st_mode & 0o111
                    or path.stat().st_size != row["size"]
                    or hashlib.sha256(path.read_bytes()).hexdigest() != row["sha256"]
                ):
                    raise ValueError("existing generated catalog was changed; refusing overwrite")
    parent.mkdir(parents=True, exist_ok=True)
    for folder in folders:
        target = parent / folder
        if target.exists():
            continue
        staging = Path(tempfile.mkdtemp(prefix=".free-stars-", dir=parent))
        try:
            for name in records:
                if name.startswith("cat/" + folder + "/"):
                    filename = Path(name).name
                    path = staging / filename
                    path.write_bytes((destination / folder / filename).read_bytes())
                    path.chmod(0o644)
            staging.chmod(0o755)
            staging.rename(target)
        finally:
            if staging.exists():
                shutil.rmtree(staging)
    return result


def main() -> int:
    import argparse

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("prepare", "verify", "install"))
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--destination", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    root = args.root.resolve()
    try:
        if args.action == "prepare":
            result = prepare(root, args.destination)
        else:
            function = install_generated if args.action == "install" else verify_outputs
            result = function(
                root,
                args.destination,
                args.destination / "gaia-reader.tsv",
                args.destination / "bright-reader.tsv",
                args.destination / "lookup.txt",
            )
    except (OSError, ValueError, KeyError, TypeError) as error:
        result = {"result": "fail", "errors": [str(error)]}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, sort_keys=True))
    return int(result["result"] != "pass")


if __name__ == "__main__":
    raise SystemExit(main())
