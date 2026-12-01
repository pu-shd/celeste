# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RETIRED_DIRECTORIES = (
    "skychart/sample_client/Qt",
    "tools/cat/gaia-dr3",
    "tools/cat/gaia-edr3",
)
RETIRED_WCS = (
    "ang2str.c",
    "nut1981.c",
    "nut2006.c",
    "shrink.c",
    "str2ang.c",
    "str2dsun.c",
    "tabsort.c",
    "ucacread.c20130208",
)


def test_superseded_source_is_absent_from_distribution_tree() -> None:
    for path in RETIRED_DIRECTORIES:
        assert not any((ROOT / path).rglob("*")), path
    for filename in RETIRED_WCS:
        assert not (ROOT / "skychart/library/wcs" / filename).exists(), filename


def test_retirements_preserve_the_application_alternatives() -> None:
    assert (ROOT / "skychart/sample_client/python/rise_set.py").is_file()
    assert (ROOT / "tools/data_pipeline/default_stars.py").is_file()
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    assert any(row["path"] == "cat/gaia-default/star.hdr" for row in manifest["files"])
    assert any(row["path"] == "cat/bright-stars/brgt.hdr" for row in manifest["files"])
    for makefile in (ROOT / "skychart/library/wcs").glob("Makefile*"):
        contents = makefile.read_text()
        for filename in RETIRED_WCS:
            if filename.endswith(".c"):
                assert Path(filename).stem + ".o" not in contents, filename
