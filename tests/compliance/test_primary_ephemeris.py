# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import csv
import json
import math
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

ROOT = Path(__file__).resolve().parents[2]


def test_independently_recorded_horizons_corpus_is_complete() -> None:
    data = json.loads((ROOT / "tests/ephemeris/horizons.json").read_text())
    assert (data["frame"], data["correction"], data["time_scale"], data["units"]) == (
        "ICRF",
        "NONE",
        "TDB",
        "AU-D",
    )
    assert len(data["records"]) == 20
    expected = []
    for record in data["records"]:
        assert len(record["vectors"]) == 26
        assert len(record["raw_sha256"]) == 64
        params = {
            k: values[0] for k, values in parse_qs(urlsplit(record["request_url"]).query).items()
        }
        assert params == record["parameters"]
        for vector in record["vectors"]:
            row = [
                record["target"],
                record["center"],
                vector["jd_tdb"],
                *vector["position_au"],
                *vector["velocity_au_per_day"],
            ]
            assert len(row) == 9 and all(math.isfinite(value) for value in row)
            expected.append(row)
    with (ROOT / "tests/ephemeris/horizons.csv").open() as stream:
        actual = [[float(value) for value in row] for row in csv.reader(stream)]
    assert actual == expected and len(actual) == 520


def test_only_new_ephemeris_install_paths_are_added() -> None:
    before = json.loads((ROOT / "tests/ephemeris/install-paths-before.json").read_text())
    after = (ROOT / "tools/data.lst").read_text().splitlines()
    # T10.5/T10.6 explicitly retire only these frozen figure/sample datasets.
    # Keep the original T4.1 vector and the complete remaining path/order check.
    retired = {
        row["installed_path"]
        for row in json.loads((ROOT / "tests/data/retired-variable-data.json").read_text())["files"]
        if row["installed_path"]
    } | {
        "data/constellation/AstronomyMag-ConstL.cln",
        "data/constellation/ReyConstL.cln",
        "data/constellation/ReyConstLCoord.cln",
        "data/constellation/TirionConstL.cln",
        "data/constellation/TirionConstLCoord.cln",
    }
    assert len(retired) == 100
    # Retain the original ephemeris vector while applying the exact NC retirement.
    from tools.compliance.star_retirement import COORDINATE_PATH, check

    report = check(ROOT)
    assert report["result"] == "pass", report["errors"]
    retired.add(COORDINATE_PATH.removeprefix("tools/"))
    assert len(retired) == 101
    ledger = json.loads((ROOT / "docs/provenance/rights-review-ledger.json").read_text())
    retired.update(ledger["installed_data_retirements"])
    retired.update(
        {
            "doc",
            "doc/releasenotes.txt",
            "doc/releasenotes_fr.txt",
            "doc/releasenotes_ru.txt",
            "doc/releasenotes_ua.txt",
        }
    )
    expected = [path for path in before if path not in retired]
    expected.insert(expected.index("data/stars"), "data/spice_eph/celeste-sun-de440s.bsp")
    assert after == expected + [f"data/jpleph/default-de441-{number}.bsp" for number in (1, 2)] + [
        "data/jpleph/catoastro-planfit.bin"
    ]
    assert len(after) == len(set(after))


def test_download_hashes_match_the_full_naif_parents() -> None:
    source = (ROOT / "skychart/fu_config_solsys.pas").read_text()
    assert "DownloadDialog1.HttpDirectDownload:=true" in source
    assert "FileSHA256(Partial)<>Hashes[I]" in source
    assert "RenameFile(Partial,Filename)" in source
    for number in (1, 2):
        recipe = json.loads((ROOT / f"data/ephemerides/default-de441-{number}.json").read_text())
        assert recipe["source_sha256"] in source
        assert recipe["source_url"].startswith("https://naif.jpl.nasa.gov/")
        assert len(recipe["segments"]) == 14


def test_native_vectors_are_mandatory_in_both_builds() -> None:
    assert "all: ephemeris-check" in (ROOT / "skychart/Makefile.in").read_text()
    assert "./scripts/ephemeris-vectors.sh" in (ROOT / "scripts/compile.sh").read_text()
    assert "tools.data_pipeline.fetch_ephemeris" in (ROOT / "Dockerfile.compile").read_text()


def test_primary_ephemeris_uses_the_application_library_path() -> None:
    planet = (ROOT / "skychart/cu_planet.pas").read_text(encoding="latin1")
    assert (
        "EphemerisLoadDate(t, de_folder1, de_folder2, AppLibraryPath(cu_calceph.libname))" in planet
    )
