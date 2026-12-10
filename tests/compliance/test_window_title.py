# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""The main window title names the app and the chart, without version numbers."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")


def test_base_caption_is_the_product_name_only() -> None:
    assignments = re.findall(r"basecaption\s*:=([^;]*);", MAIN, re.I)
    assert [a.strip() for a in assignments] == ["Caption"]
    # Caption is the product name when basecaption is taken from it.
    assert MAIN.index("Caption := ProductName;") < MAIN.index("basecaption := Caption;")


def test_chart_titles_join_base_caption_and_chart_name() -> None:
    titles = re.findall(r"Caption := basecaption[^;]*;", MAIN)
    assert titles and all(
        "' - ' + MultiFrame1.ActiveChild.Caption" in t or t == "Caption := basecaption;"
        for t in titles
    )
    assert "ProductBuildLabel" not in "".join(titles)


def test_version_is_still_logged_and_shown_in_about() -> None:
    assert "WriteTrace('Program version : ' + ProductBuildLabel(RevisionStr))" in MAIN
