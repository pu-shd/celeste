# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS the Telescope menu offers only what the telescope can do now:
Sync and Track Telescope while connected, one Slew item that is Abort Slew
while slewing (so a second slew cannot be started by mistake), and the INDI
control panel only while an INDI server can answer. Before, every item was
available whatever the state. These checks keep the main form feeding the
menu its state, as the chart changes and as the menu opens, on macOS only."""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_telescope_menu.pas").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")


def _procedure(name: str) -> str:
    start = MAIN.index(f"procedure Tf_main.{name}")
    return MAIN[start : MAIN.index("\nend;\n", start)]


def test_the_menu_updates_as_it_opens_and_as_the_chart_changes() -> None:
    assert "    SubTelescope.OnClick := UpdateTelescopeMenu;\n" in MAIN
    update = _procedure("UpdateBtn")
    assert "{$ifdef LCLCocoa}\n      UpdateTelescopeMenu(nil);\n      {$endif}" in update


def test_the_menu_is_fed_the_chart_state() -> None:
    body = _procedure("UpdateTelescopeMenu")
    assert "State.Connected := Connect1.Checked;" in body
    # A manual mount has no driver to ask whether it slews.
    assert "State.Slewing := State.Connected and not State.Manual and" in body
    assert "IndiServerAvailable(sc.cfgsc.IndiServerHost)" in body
    assert "(Sender = SubTelescope) or (GetTickCount64 - IndiServerChecked > 3000)" in body
    assert (
        "ShowTelescopeMenu(State, MenuTelescopeSlew, MenuTelescopeAbortSlew, TelescopeSlew," in body
    )


def test_slew_and_abort_are_one_item() -> None:
    assert "    Wanted := Abort\n" in UNIT
    assert "AbortItem.Visible := False;" in UNIT
    assert "Sync.Enabled := State.Connected and not State.Manual;" in UNIT
    assert "Track.Enabled := State.Connected;" in UNIT


def test_a_local_indi_server_is_its_process() -> None:
    assert "Result := ProcessRunning('indiserver')" in UNIT
    assert "external 'c' name 'proc_listallpids'" in UNIT


def test_the_notice_test_runs() -> None:
    assert "tests/notices/telescope-menu.pas" in SUITE
    assert '"PASS: [0-9]+ telescope menu checks"' in SUITE
