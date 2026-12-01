# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Mechanical dataset coverage, integrity and explicitly unresolved-rights checks."""

from __future__ import annotations

import hashlib
import json
import re
import tarfile
from pathlib import Path
from typing import Any
from urllib.parse import urlsplit

from tools.compliance import lcl_grants, xorg_rgb_grant
from tools.compliance.scan_policy import APPROVED, compatible

DATA_LICENSES = APPROVED | frozenset(
    {
        "CC0-1.0",
        "CC-BY-SA-3.0-IGO",
        "BSD-2-Clause",
        "NTP-0",
        "LicenseRef-NAIF-Kernels",
        "LicenseRef-NASA-Public-Domain",
        "LicenseRef-JPL-Image-Use",
        "LicenseRef-PDS-Stooke-Public-Domain",
        "LicenseRef-STScI-Public-Domain",
        "LicenseRef-NASA-Media-Use",
        "LicenseRef-Verbatim-License-Text",
        "LicenseRef-MPC-Data",
        "LicenseRef-Espenak-Reproduction",
    }
)
INITIAL_UNAVAILABLE = frozenset(
    [
        "data/common_names/StarsNames_uk.txt",
        "data/language/lclstrconsts.oc.po",
        "data/planet/amalthea.jpg",
        "data/planet/epimetheus.jpg",
        "data/planet/janus.jpg",
        "data/planet/phoebe.jpg",
        "data/planet/prometheus.jpg",
        "data/planet/proteus.jpg",
        "doc/releasenotes_ru.txt",
        "doc/releasenotes_ua.txt",
    ]
)
SHA256 = re.compile(r"[0-9a-f]{64}")
IERS_LEAP_SECONDS = {
    "path": "data/deltat/leap-seconds.list",
    "source_path": "tools/data/deltat/leap-seconds.list",
    "sha256": "db5a895f16853b03bfc865e8d68f9fc8710ef1740e3400c701cd46a5bbbc3433",
    "size": 5065,
    "license": "LicenseRef-IERS-Leap-Seconds-Public-Domain",
    "origin": "https://hpiers.obspm.fr/iers/bul/bulc/ntp/leap-seconds.list",
    "evidence": "LICENSES/LicenseRef-IERS-Leap-Seconds-Public-Domain.txt",
}
IAU_STANDARD_STAR_NAMES = {
    "path": "data/common_names/StarsNames.txt",
    "source_path": "tools/data/common_names/StarsNames.txt",
    "sha256": "02f6cf06ac1c28d59dc006ea192c0c4d8858a67d604f44ab515a4e5041c05298",
    "size": 8039,
    "license": "LicenseRef-IAU-Standard-Star-Names",
    "origin": "https://exopla.net/star-names/modern-iau-star-names/",
    "pipeline": "tools/data_pipeline/common_names.py",
    "evidence": "docs/provenance/reviewed-object-names.md",
}
JPL_COMET_SAMPLES = {
    "data/sample/Cometsample.dat": (
        "637ecbf4be0a4e5e19656014e5a1a2bcc107f7eea6090115dc3737469157a932",
        220707,
    ),
    "data/sample/historical_comet.txt": (
        "9447d4373324e7a43b4e1522f677b7df0b82527a3021ead8d598381c8565ad65",
        53800,
    ),
}
USNO_RSPC_EARTH_ORIENTATION = {
    "data/deltat/finals.data": (
        "2cb2d54d4616b12a6ba04008bfdd9be1ce4a3579de7dde802ebf03e0682b7199",
        1584977,
    ),
    "data/deltat/deltat.txt": (
        "c01179d7ff6aa4f87c9e4c929b6bd5ca7bbcda3b4d6b3496478cab2204293bb8",
        16375,
    ),
}


def digest(path: Path) -> str:
    value = hashlib.sha256()
    with path.open("rb") as stream:
        while chunk := stream.read(1024 * 1024):
            value.update(chunk)
    return value.hexdigest()


def safe_file(root: Path, name: Any) -> Path:
    if not isinstance(name, str) or not name or "\x00" in name:
        raise ValueError("missing or unparsed relative path")
    relative = Path(name)
    if relative.is_absolute() or ".." in relative.parts or "\\" in name or str(relative) != name:
        raise ValueError("unsafe relative path")
    path = root / relative
    if not path.resolve().is_relative_to(root.resolve()) or not path.is_file():
        raise ValueError("missing or escaping source/evidence file")
    return path


def safe_data_path(name: Any) -> bool:
    return (
        isinstance(name, str)
        and bool(name)
        and "\x00" not in name
        and "\\" not in name
        and str(Path(name)) == name
        and not Path(name).is_absolute()
        and ".." not in Path(name).parts
        and len(Path(name).parts) > 1
        and Path(name).parts[0] in {"data", "cat"}
    )


def validated_star_recipe(root: Path, rows: list[dict[str, Any]]) -> dict[str, dict[str, Any]]:
    if not any(row.get("generation_recipe") == "data/stars/catalogs.json" for row in rows):
        return {}
    from tools.data_pipeline.default_stars import read_recipe

    return read_recipe(root)


def limited_star_facts(root: Path, row: dict[str, Any], records: dict[str, dict[str, Any]]) -> bool:
    if row.get("license") != "LicenseRef-BSC5-Limited-Facts":
        return False
    name = row.get("path")
    if not isinstance(name, str) or not name.startswith("cat/bright-stars/brgt"):
        return False
    record = records.get(name)
    if record is None or any(row.get(key) != record[key] for key in ("sha256", "size", "license")):
        return False
    manifest = json.loads(safe_file(root, "data/stars/default-inputs.json").read_text())
    bright = manifest.get("bright", {})
    return (
        row.get("generation_recipe") == "data/stars/catalogs.json"
        and row.get("generation_member") == name
        and row.get("source_path") == "tools/" + name
        and row.get("evidence") == "LICENSES/LicenseRef-BSC5-Limited-Facts.txt"
        and bright.get("rows") == 70
        and bright.get("sha256")
        == "f8321a8e955541fec821551334f5c34932c72c0643520a26ca93434deec9f92c"
        and bright.get("source_input_sha256")
        == "5b500a6306d1c29b8743d99abb30148debe551931117aa9ca0514a393a9b6032"
    )


def source_identity(
    root: Path,
    row: dict[str, Any],
    *,
    star_records: dict[str, dict[str, Any]] | None = None,
) -> tuple[str, int]:
    source = row.get("source_path")
    if (
        not isinstance(source, str)
        or not source.startswith(
            (
                "tools/data/",
                "tools/cat/",
                "BaseData/",
                "system_integration/MacOSX/data/",
                "native-sources/xplanet/xplanet-r224/",
            )
        )
        or str(Path(source)) != source
        or ".." in Path(source).parts
        or "\\" in source
    ):
        raise ValueError("unsafe dataset source path")
    path = root / source
    recipe = row.get("generation_recipe")
    if recipe == "data/stars/catalogs.json":
        recipe_path = safe_file(root, recipe)
        if digest(recipe_path) != row.get("generation_recipe_sha256"):
            raise ValueError("generated star recipe identity changed")
        star_members = (
            star_records if star_records is not None else validated_star_recipe(root, [row])
        )
        name = row.get("generation_member")
        record = star_members.get(name) if isinstance(name, str) else None
        if (
            record is None
            or source != "tools/" + str(name)
            or row.get("path") != name
            or any(row.get(key) != record[key] for key in ("sha256", "size", "license"))
        ):
            raise ValueError("generated star member differs from the reviewed recipe")
        if path.exists():
            if path.is_symlink() or not path.is_file() or path.stat().st_mode & 0o111:
                raise ValueError("generated star output is not a regular non-executable file")
            if (digest(path), path.stat().st_size) != (record["sha256"], record["size"]):
                raise ValueError("generated star output changed")
        return record["sha256"], record["size"]
    if recipe is not None and not path.is_file():
        if not isinstance(recipe, str) or not recipe.startswith(
            ("data/ephemerides/", "data/native/")
        ):
            raise ValueError("unsafe generation recipe path")
        recipe_path = safe_file(root, recipe)
        if digest(recipe_path) != row.get("generation_recipe_sha256"):
            raise ValueError("generation recipe identity changed")
        data = json.loads(recipe_path.read_text())
        member = row.get("generation_member")
        if member is not None:
            if source != "native-sources/xplanet/xplanet-r224/" + str(member):
                raise ValueError("generation member differs from source path")
            records = [r for r in data.get("files", []) if r.get("path") == member]
            if len(records) != 1:
                raise ValueError("missing or duplicate generation member")
            return records[0]["sha256"], records[0]["size"]
        if data.get("sha256") != row.get("sha256"):
            raise ValueError("generation recipe/output checksum differs")
        return row["sha256"], row["size"]
    path = safe_file(root, row.get("source_path"))
    member_name = row.get("archive_member")
    if member_name is None:
        return digest(path), path.stat().st_size
    if digest(path) != row.get("source_archive_sha256"):
        raise ValueError("source archive checksum differs")
    if not safe_data_path("data/" + str(member_name)):
        raise ValueError("unsafe archive member")
    with tarfile.open(path) as archive:
        member = archive.getmember(member_name)
        if not member.isfile() or member.size > 1024 * 1024 * 1024:
            raise ValueError("unsupported or oversized data member")
        stream = archive.extractfile(member)
        if stream is None:
            raise ValueError("missing data member")
        value = hashlib.sha256()
        with stream:
            while chunk := stream.read(1024 * 1024):
                value.update(chunk)
        return value.hexdigest(), member.size


def check(
    root: Path,
    manifest: dict[str, Any],
    known_pending: dict[str, str],
    *,
    expected: set[str],
    baseline: dict[str, str] | None = None,
    require_approved: bool = False,
    installed: Path | None = None,
    native_paths: frozenset[str] = frozenset(),
) -> dict[str, Any]:
    errors: list[str] = []
    pending: list[str] = []
    seen: set[str] = set()
    rows = manifest.get("files")
    if manifest.get("schema_version") != 1 or not isinstance(rows, list) or not rows:
        errors.append("missing, empty or unsupported data manifest")
        rows = []
    if not expected:
        errors.append("shipped dataset inventory is empty")
    if any(not safe_data_path(name) for name in expected):
        errors.append("unsafe expected dataset path")
    star_records = {}
    lcl_records = {}
    xorg_records = {}
    try:
        lcl_records = lcl_grants.load(root)
    except (OSError, ValueError, KeyError, TypeError) as error:
        errors.append("invalid LCL translation evidence: " + str(error))
    try:
        xorg_records = xorg_rgb_grant.load(root)
    except (OSError, ValueError, KeyError, TypeError) as error:
        errors.append("invalid X.org RGB evidence: " + str(error))
    try:
        star_records = validated_star_recipe(root, [row for row in rows if isinstance(row, dict)])
    except (OSError, ValueError, KeyError, TypeError) as error:
        errors.append("invalid generated star recipe: " + str(error))
    for row in rows:
        if not isinstance(row, dict) or not safe_data_path(row.get("path")):
            errors.append("unparsed or unsafe dataset record")
            continue
        name = row["path"]
        if name in seen:
            errors.append(f"duplicate dataset: {name}")
        seen.add(name)
        if name not in expected:
            errors.append(f"unshipped or undocumented installation source: {name}")
        checksum, size = row.get("sha256"), row.get("size")
        if (
            not isinstance(checksum, str)
            or not SHA256.fullmatch(checksum)
            or type(size) is not int
            or size < 0
        ):
            errors.append(f"missing or invalid dataset size/checksum: {name}")
            continue
        try:
            if source_identity(root, row, star_records=star_records) != (checksum, size):
                errors.append(f"source dataset size/checksum differs: {name}")
            pipeline = row.get("pipeline")
            safe_file(root, pipeline)
            if not isinstance(pipeline, str) or not pipeline.startswith(
                ("tools/data-pipeline/", "tools/data_pipeline/")
            ):
                raise ValueError("pipeline must be a repository data pipeline")
            origin = row.get("origin")
            if not isinstance(origin, str) or any(ord(c) <= 32 for c in origin):
                raise ValueError("missing or unsafe origin URL")
            url = urlsplit(origin)
            if (
                url.scheme != "https"
                or not url.hostname
                or url.username is not None
                or url.password is not None
            ):
                raise ValueError("origin must be credential-free HTTPS")
            if installed is not None:
                target = safe_file(installed, name)
                if target.is_symlink() or (digest(target), target.stat().st_size) != (
                    checksum,
                    size,
                ):
                    raise ValueError("installed dataset missing or changed")
        except (OSError, ValueError, KeyError, tarfile.TarError) as error:
            errors.append(f"invalid dataset evidence: {name}: {error}")
        license_id = row.get("license")
        if row.get("review") == "pending" and license_id == "NOASSERTION":
            if known_pending.get(name) != checksum:
                errors.append(f"new or changed unresolved dataset: {name}")
            else:
                pending.append(name)
        elif (
            row.get("review") == "approved"
            and isinstance(license_id, str)
            and (
                compatible(license_id, DATA_LICENSES)
                or limited_star_facts(root, row, star_records)
                or lcl_grants.matches(lcl_records, row)
                or xorg_rgb_grant.matches(xorg_records, row)
                or all(row.get(key) == value for key, value in IERS_LEAP_SECONDS.items())
                or all(row.get(key) == value for key, value in IAU_STANDARD_STAR_NAMES.items())
                or (
                    license_id == "LicenseRef-JPL-SSD-Public-Domain"
                    and JPL_COMET_SAMPLES.get(name) == (checksum, size)
                    and row.get("source_path") == "tools/" + name
                    and row.get("pipeline") == "tools/data_pipeline/comet_samples.py"
                    and row.get("evidence") == "docs/provenance/comet-samples.md"
                )
                or (
                    license_id == "LicenseRef-USNO-RSPC-Earth-Orientation"
                    and USNO_RSPC_EARTH_ORIENTATION.get(name) == (checksum, size)
                    and row.get("source_path") == "tools/" + name
                    and row.get("pipeline") == "tools/data_pipeline/earth_orientation.py"
                    and row.get("origin") == "https://maia.usno.navy.mil/ser7/finals.daily.extended"
                    and row.get("evidence") == "docs/provenance/earth-orientation.md"
                )
            )
        ):
            try:
                proof = safe_file(root, row.get("evidence"))
                if digest(proof) != row.get("evidence_sha256"):
                    raise ValueError("rights evidence checksum differs")
            except (OSError, ValueError) as error:
                errors.append(f"missing reviewed rights evidence: {name}: {error}")
        else:
            errors.append(f"unknown or unreviewed dataset rights: {name}")
    for name in sorted(expected - seen):
        errors.append(f"shipped dataset missing from manifest: {name}")
    for name in sorted(known_pending.keys() - set(pending)):
        errors.append(f"stale unresolved-dataset record: {name}")
    if baseline is not None:
        for name, checksum in known_pending.items():
            if baseline.get(name) != checksum:
                errors.append(f"unresolved dataset cannot be added or rehashed: {name}")
    if require_approved and pending:
        errors.append("unresolved dataset rights prevent release approval")
    if installed is not None:
        actual: set[str] = set()
        for folder in ("data", "cat"):
            for path in (installed / folder).rglob("*"):
                if path.is_file() or path.is_symlink():
                    name = path.relative_to(installed).as_posix()
                    if name in native_paths:
                        with path.open("rb") as stream:
                            header = stream.read(8)
                        if path.is_symlink() or header != b"\xcf\xfa\xed\xfe\x0c\x00\x00\x01":
                            errors.append(f"native exclusion is not an arm64 Mach-O: {name}")
                    else:
                        actual.add(name)
        for name in sorted(actual - seen):
            errors.append(f"unlisted installed dataset: {name}")
        for name in sorted(native_paths):
            if not safe_data_path(name) or not (installed / name).is_file():
                errors.append(f"missing or unsafe native exclusion: {name}")
    result = "fail" if errors else ("pass-with-known-pending" if pending else "pass")
    return {
        "result": result,
        "release_approved": result == "pass",
        "files": len(seen),
        "pending": sorted(pending),
        "errors": errors,
    }


def inventory(root: Path, sources: dict[str, Any]) -> set[str]:
    """Read installation inputs independently of the provenance manifest."""
    if sources.get("schema_version") != 1:
        raise ValueError("unsupported installer inventory")
    generated = sources.get("generated")
    archives = sources.get("archives")
    native = sources.get("native_paths")
    if (
        not isinstance(generated, list)
        or not isinstance(archives, list)
        or not isinstance(native, list)
    ):
        raise ValueError("missing installer inventory sections")
    unavailable = set(sources.get("unavailable", []))
    if unavailable - INITIAL_UNAVAILABLE:
        raise ValueError("new unavailable dataset exclusion")
    for name in unavailable:
        if (root / "tools" / name).exists():
            raise ValueError("stale unavailable dataset exclusion")
    generated_directories = sources.get("generated_directories", [])
    if (
        not isinstance(generated_directories, list)
        or len(generated_directories) != len(set(generated_directories))
        or set(generated_directories) - {"cat/gaia-default", "cat/bright-stars"}
    ):
        raise ValueError("unreviewed generated installation directory")
    if generated_directories:
        star_members = validated_star_recipe(
            root, [{"generation_recipe": "data/stars/catalogs.json"}]
        )
        if not set(star_members) <= set(generated):
            raise ValueError("generated star inventory omits recorded members")
    expected: set[str] = set()
    used_directories = set()
    for filename in ("data.lst", "cat.lst"):
        for name in (root / "tools" / filename).read_text().splitlines():
            if not name or name.startswith("doc/") or name in {"doc", "data", "cat"}:
                continue
            if not safe_data_path(name):
                raise ValueError("unsafe installer source")
            source = root / "tools" / name
            if name in generated_directories:
                if source.is_symlink() or (source.exists() and not source.is_dir()):
                    raise ValueError("unsafe generated installation directory")
                used_directories.add(name)
                continue
            if source.is_dir():
                continue
            if name in unavailable:
                continue
            if not source.is_file() and name not in generated:
                raise ValueError(f"missing installer source: {name}")
            if name in expected:
                raise ValueError(f"duplicate installer source: {name}")
            expected.add(name)
    if used_directories != set(generated_directories):
        raise ValueError("stale generated installation directory")
    for entry in sources.get("prepared_files", []):
        name = entry.get("path")
        if not safe_data_path(name) or name in expected:
            raise ValueError("unsafe or duplicate prepared dataset")
        recipe_name = entry.get("recipe")
        if not isinstance(recipe_name, str) or not recipe_name.startswith("data/native/"):
            raise ValueError("unsafe prepared dataset recipe path")
        metadata = safe_file(root, recipe_name)
        if digest(metadata) != entry.get("recipe_sha256"):
            raise ValueError("prepared dataset recipe hash changed")
        records = [
            r
            for r in json.loads(metadata.read_text()).get("files", [])
            if r.get("path") == entry.get("member")
        ]
        if len(records) != 1 or entry.get("source_path") != (
            "native-sources/xplanet/xplanet-r224/" + str(entry.get("member"))
        ):
            raise ValueError("missing or inconsistent prepared data member")
        expected.add(name)
    for archive in archives:
        if not isinstance(archive, dict) or not isinstance(archive.get("files"), list):
            raise ValueError("unparsed installer archive")
        path = root / archive["source_path"]
        if path.is_file():
            safe_file(root, archive["source_path"])
            if digest(path) != archive.get("sha256"):
                raise ValueError("installer archive checksum differs")
            with tarfile.open(path) as data:
                members = {m.name for m in data.getmembers() if m.isfile()}
                declared = {row["member"] for row in archive["files"]}
                if members != declared:
                    raise ValueError("installer archive contains unlisted or missing members")
        elif not archive.get("fetched_archive"):
            raise ValueError("missing installer archive")
        for entry in archive["files"]:
            name = entry["path"]
            if not safe_data_path(name):
                raise ValueError("unsafe installer archive output")
            if name not in native:
                expected.add(name)
    if not expected or set(generated) - expected or any(not safe_data_path(n) for n in native):
        raise ValueError("empty or inconsistent installer inventory")
    return expected


def main() -> int:
    import argparse

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--baseline", type=Path)
    parser.add_argument("--installed", type=Path)
    parser.add_argument("--require-approved", action="store_true")
    parser.add_argument("--output", type=Path, default=Path("build/data-provenance-summary.json"))
    args = parser.parse_args()
    root = args.root.resolve()
    try:
        sources = json.loads((root / "data/install-sources.json").read_text())
        manifest = json.loads((root / "data/PROVENANCE.json").read_text())
        pending = json.loads((root / "data/known-pending.json").read_text())
        baseline = json.loads(args.baseline.read_text()) if args.baseline else None
        result = check(
            root,
            manifest,
            pending,
            expected=inventory(root, sources),
            baseline=baseline,
            installed=args.installed,
            native_paths=frozenset(sources["native_paths"]),
            require_approved=args.require_approved,
        )
    except (OSError, ValueError, KeyError, TypeError, tarfile.TarError) as error:
        result = {"result": "fail", "release_approved": False, "errors": [str(error)]}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2) + "\n")
    print(
        json.dumps(
            {
                "result": result["result"],
                "files": result.get("files", 0),
                "pending": len(result.get("pending", [])),
                "release_approved": result["release_approved"],
                "errors": result["errors"],
                "report": str(args.output),
            },
            sort_keys=True,
        )
    )
    return 1 if result["result"] == "fail" else 0


if __name__ == "__main__":
    raise SystemExit(main())
