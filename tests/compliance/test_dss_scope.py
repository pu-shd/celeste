# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors

import json
import re
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]


@pytest.mark.parametrize(
    "relative", ["skychart/library/getdss", "skychart/cat/RealSky", "tools/cat/RealSky"]
)
def test_unlicensed_cdrom_inputs_are_removed(relative: str) -> None:
    assert not (ROOT / relative).exists(), f"retired DSS CD-ROM input remains: {relative}"


@pytest.mark.parametrize("relative", ["install_darwin.sh", "skychart/library/Makefile.in"])
def test_retired_cdrom_library_is_not_built_or_installed(relative: str) -> None:
    assert "getdss" not in (ROOT / relative).read_text().casefold()


def test_picture_settings_expose_online_surveys_without_cdrom_controls() -> None:
    form = (ROOT / "skychart/fu_config_pictures.lfm").read_text()
    names = set(re.findall(r"^\s*object (\w+):", form, re.M))
    assert "OnlineDSSList" in names, "online survey selection must remain"
    retired = {
        "OnlineDSS",
        "RealSkyNorth",
        "RealSkySouth",
        "DSS102CD",
        "realskydir",
        "realskydrive",
        "realskyfile",
        "realskymax",
        "realskymb",
        "reallist",
        "usesubsample",
    }
    assert not (names & retired), f"retired CD-ROM controls remain: {names & retired}"
    assert "realsky" not in form.casefold()


def test_download_dialog_has_no_plate_picker() -> None:
    form = (ROOT / "skychart/pu_getdss.lfm").read_text()
    assert "TCatoHTMLView" in form, "online error/status view must remain"
    assert "TDownloadDialog" in form, "online HTTP downloader must remain"
    assert "TListBox" not in form, "retired plate selection must be removed"


@pytest.mark.parametrize(
    "control",
    ["Label6", "Panel2", "GroupBox3", "Label72", "Label73", "Label74", "Label75", "Label77"],
)
def test_removed_picture_control_has_no_pascal_reference(control: str) -> None:
    source = (ROOT / "skychart/fu_config_pictures.pas").read_text()
    assert re.search(r"\b" + control + r"\b", source, re.I) is None


@pytest.mark.parametrize("filename", ["tools/cat.lst", "tools/dir.lst"])
def test_install_paths_remove_only_realsky_entries(filename: str) -> None:
    before = json.loads((ROOT / "tests/dss/install-paths-before.json").read_text())[filename]
    expected = {path for path in before if "realsky" not in path.casefold()}
    # T10.7 adds only the two mandatory catalog attribution notices.
    if filename == "tools/cat.lst":
        expected |= {"cat/openngc/NOTICE.txt", "cat/DSoutlines/NOTICE.txt"}
    # T10.8 replaces exactly the reviewed star payload; the DSS oracle stays intact.
    from tools.compliance.star_retirement import check
    from tools.data_pipeline.default_stars import read_recipe

    report = check(ROOT)
    assert report["result"] == "pass", report["errors"]
    retired_stars = json.loads((ROOT / "data/stars/retired-inputs.json").read_text())
    expected -= {row["path"].removeprefix("tools/") for row in retired_stars["files"]}
    expected.discard("cat/xhip")
    expected.discard("cat/xhip/src")
    expected |= {"cat/gaia-default", "cat/bright-stars"}
    if filename == "tools/cat.lst":
        expected |= set(read_recipe(ROOT))
    actual = set((ROOT / filename).read_text().splitlines())
    assert actual == expected
