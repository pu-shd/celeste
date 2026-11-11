# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import re
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]


@pytest.mark.parametrize("name", ["skychart/cdc.lpr", "skychart/catgen.lpr", "varobs/varobs.lpr"])
def test_cocoa_startup_restores_bundle_icon_after_lazarus_mainicon_load(name: str) -> None:
    text = (ROOT / name).read_text()
    after_initialize = text.split("Application.Initialize;", 1)[1]
    assert re.match(
        r"\s*\{\$IFDEF DARWIN\}\s*//[^\n]+\n\s*Application.Icon.Clear;\s*\{\$ENDIF\}",
        after_initialize,
    ), "Cocoa must restore CFBundleIconFile after Lazarus loads MAINICON"


def test_native_cocoa_restore_vectors_are_required_and_counted() -> None:
    script = (ROOT / "scripts/about-credit.sh").read_text()
    assert "tests/notices/bundle-icons.pas" in script
    assert "PASS: 4 Cocoa bundle icon restoration checks" in script
    assert "--without-restore" in script
