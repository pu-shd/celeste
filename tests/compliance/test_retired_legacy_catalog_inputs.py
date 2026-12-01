# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RETIRED = {
    "abell",
    "barnard",
    "gcm",
    "gcvs",
    "gpn",
    "gsc",
    "hcg",
    "iau-star-names",
    "lbn",
    "ngc2000",
    "ocl",
    "pgc",
    "ppmxl",
    "sac",
    "sh-2",
    "specialized",
    "starindex",
    "synscan",
    "tycho2",
    "ucac2",
    "ucac3",
    "ucac4",
    "vdB",
    "vsx",
    "wds",
}


def test_legacy_catalog_conversion_trees_stay_out_of_release_source() -> None:
    for name in sorted(RETIRED):
        assert not (ROOT / "tools/cat" / name).exists(), name


def test_installed_catalogs_do_not_depend_on_retired_source() -> None:
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    for row in manifest["files"]:
        source = Path(row["source_path"])
        if source.is_relative_to("tools/cat"):
            assert source.parts[2] not in RETIRED, source
    catalogs = {
        row["path"].split("/")[1] for row in manifest["files"] if row["path"].startswith("cat/")
    }
    assert catalogs == {"DSoutlines", "bright-stars", "gaia-default", "milkyway", "openngc"}
    assert (ROOT / "skychart/catgen.lpi").is_file()
