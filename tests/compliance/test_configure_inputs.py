# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors

import re
from pathlib import Path

import pytest


def test_every_configure_input_directory_has_its_makefile() -> None:
    root = Path(__file__).resolve().parents[2]
    match = re.search(r'^dirs="([^"]+)"', (root / "configure").read_text(), re.M)
    assert match is not None, "configure must declare its input directory list"
    directories = match[1].replace("\\\n", " ").split()
    assert directories, "configure input list must not be empty"
    missing = [name for name in directories if not (root / name / "Makefile.in").is_file()]
    assert not missing, f"configure references removed/missing make inputs: {missing}"


@pytest.mark.parametrize(
    "filename",
    ["skychart/cdc.lpr", "skychart/sample_client/astrolabe/astrolabe_static.lpr", "configure.cmd"],
)
def test_entry_points_do_not_reference_the_removed_xml_package(filename: str) -> None:
    root = Path(__file__).resolve().parents[2]
    assert "xmlparser" not in (root / filename).read_text().casefold()
