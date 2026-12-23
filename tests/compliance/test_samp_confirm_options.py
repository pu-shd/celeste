# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Each SAMP "Ask for confirmation" check box keeps its own setting.

Upstream's handlers for the image and table boxes copied the coordinates
box instead, so asking before loading an image or a table followed the
coordinates choice and the boxes' own clicks were lost. Telescope and
SAMP Settings on macOS set each box by itself, which made this show."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CODE = (ROOT / "skychart/fu_config_system.pas").read_text(encoding="latin-1")


def handler(name: str) -> str:
    found = re.search(rf"procedure Tf_config_system\.{name}\(.*?\nend;", CODE, re.S)
    assert found, name
    return found.group(0)


def test_each_confirmation_box_sets_its_own_setting() -> None:
    expected = {
        "CheckBox1Change": "cmain.SampConfirmCoord := CheckBox1.Checked;",
        "CheckBox2Change": "cmain.SampConfirmImage := CheckBox2.Checked;",
        "CheckBox3Change": "cmain.SampConfirmTable := CheckBox3.Checked;",
    }
    for name, line in expected.items():
        assert line in handler(name), name


def test_each_box_shows_its_own_setting() -> None:
    for box, setting in (
        ("CheckBox1", "SampConfirmCoord"),
        ("CheckBox2", "SampConfirmImage"),
        ("CheckBox3", "SampConfirmTable"),
    ):
        assert f"{box}.Checked := cmain.{setting};" in CODE, box
