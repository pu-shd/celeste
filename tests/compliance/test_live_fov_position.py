# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, View > Set FOV and View > Position have no OK, Apply or Cancel:
the chart follows each change once typing or dragging pauses, and the title
bar closes the window. Both reuse TLiveSettings, which the Setup windows
already use. It hides the button bar, polls the controls, applies a change
once they settle, and applies a pending change on close. The upstream forms
are untouched; the main form attaches the helper under LCLCocoa, so Linux
keeps OK, Apply and Cancel."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")


def handler(name: str) -> str:
    start = MAIN.index(f"procedure Tf_main.{name}(Sender: TObject);")
    return MAIN[start : MAIN.index("\nend;", start)]


def cocoa(body: str) -> str:
    match = re.search(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", body, re.S)
    assert match
    return match.group(1)


def test_set_fov_applies_each_change_without_buttons() -> None:
    body = handler("ZoomBarExecute")
    live = cocoa(body)
    assert "TLiveSettings.Attach(f_zoom, f_zoom.BitBtn1, ZoomBarApply)" in live
    # The buttons sit on the form itself, so Cancel and Apply are hidden
    # too, and none answers Return or Escape.
    for line in (
        "f_zoom.BitBtn1.Default := False;",
        "f_zoom.BitBtn2.Cancel := False;",
        "f_zoom.BitBtn2.Visible := False;",
        "f_zoom.BitBtn3.Visible := False;",
        "f_zoom.ClientHeight := f_zoom.BitBtn1.Top;",
    ):
        assert line in live
    # Attached once, before the window is shown.
    assert "if LiveZoom = nil then" in live
    assert body.index("TLiveSettings.Attach") < body.index("f_zoom.showmodal;")


def test_position_applies_each_change_without_buttons() -> None:
    body = handler("PositionExecute")
    live = cocoa(body)
    assert "if LivePosition = nil then" in live
    assert "TLiveSettings.Attach(f_position, f_position.Panel5, PositionApply)" in live
    assert body.index("TLiveSettings.Attach") < body.index("f_position.showmodal;")


def test_linux_keeps_ok_apply_and_cancel() -> None:
    zoom = (ROOT / "skychart/pu_zoom.lfm").read_text(encoding="latin-1")
    position = (ROOT / "skychart/pu_position.lfm").read_text(encoding="latin-1")
    for name in ("BitBtn1", "BitBtn2", "BitBtn3"):
        assert f"object {name}: TBitBtn" in zoom
    panel = position[position.index("object Panel5: TPanel") :]
    for name in ("Button1", "Button2", "Button4"):
        assert f"object {name}: TButton" in panel
    assert "if f_zoom.modalresult = mrOk then" in handler("ZoomBarExecute")
    assert "if f_position.modalresult = mrOk then" in handler("PositionExecute")
