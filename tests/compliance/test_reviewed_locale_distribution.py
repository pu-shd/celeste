# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LANGUAGES = ROOT / "tools/data/language"


def test_locale_menu_covers_exactly_the_reviewed_installed_locales() -> None:
    manifest = json.loads((ROOT / "data/PROVENANCE.json").read_text())
    rows = [row for row in manifest["files"] if row["path"].startswith("data/language/")]
    assert all(row["review"] == "approved" for row in rows)
    available = {
        Path(row["path"]).name.removeprefix("skychart.").removesuffix(".po")
        for row in rows
        if Path(row["path"]).name.startswith("skychart.") and row["path"].endswith(".po")
    }
    menu = (LANGUAGES / "skychart.lang").read_text().splitlines()
    codes = [line.split()[0] for line in menu]
    assert len(codes) == len(set(codes)) == 19
    assert set(codes) == available
    assert {"en", "fr", "zh_CN"} <= available


def test_simplified_chinese_widgets_use_the_original_reviewed_lazarus_file() -> None:
    assert (LANGUAGES / "lclstrconsts.zh_CN.po").read_bytes() == (
        LANGUAGES / "lclstrconsts.zh-cn.po"
    ).read_bytes()
