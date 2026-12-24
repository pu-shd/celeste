# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS the Setup windows apply each change as it is made, without OK,
Apply or Cancel, and Setup drops Save configuration now, All configuration
options and Reset chart and options. Linux and upstream keep the buttons and
menu items, so every change stays under LCLCocoa in pu_main."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_live_settings.pas").read_text(encoding="utf-8")
CREDIT = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")
DOC = (ROOT / "docs/provenance/standalone-bundle.md").read_text(encoding="utf-8")

# Setup window, its button bar and the Apply button's click handler.
WINDOWS = {
    "Calendar": ("Panel1", "Button2"),
    "Time": ("Panel1", "Button2"),
    "Chart": ("Panel1", "Button4"),
    "Solsys": ("Panel1", "Button2"),
    "System": ("Panel1", "Button2"),
    "Internet": ("Panel1", "Button2"),
    "Pictures": ("Panel2", "Button2"),
    "Catalog": ("Panel1", "Button2"),
    "Display": ("Panel1", "Button4"),
}


def _cocoa_blocks() -> list[str]:
    return re.findall(r"\{\$ifdef LCLCocoa\}.*?\{\$endif\}", MAIN, re.S)


def _in_cocoa(text: str) -> bool:
    return any(text in block for block in _cocoa_blocks())


def test_each_setup_window_applies_live_on_macos() -> None:
    for name, (bar, apply) in WINDOWS.items():
        form = f"Config{name}"
        line = f"TLiveSettings.Attach({form}, {form}.{bar}, {form}.{apply}Click);"
        assert _in_cocoa(line), name
        created = f"Config{name} := Tf_config{name.lower()}.Create(self);\n{{$ifdef LCLCocoa}}"
        assert created in MAIN, name


def test_bars_hold_only_the_dialog_buttons() -> None:
    """Hiding the bar must not hide a setting: each bar holds OK, Apply,
    Cancel and Help, and the named Apply button is the one whose caption is
    Apply."""
    for name, (bar, apply) in {**WINDOWS, "Observatory": ("Panel1", "Button2")}.items():
        lfm = (ROOT / f"skychart/pu_config_{name.lower()}.lfm").read_text(encoding="latin-1")
        children = re.findall(r"^    object (\w+): (\w+)", lfm, re.M)
        assert re.search(rf"^  object {bar}: TPanel", lfm, re.M), name
        assert len(children) == 4 and all(kind == "TButton" for _, kind in children), name
        pas = (ROOT / f"skychart/pu_config_{name.lower()}.pas").read_text(encoding="latin-1")
        assert f"{apply}.Caption := rsApply;" in pas, name


def test_observatory_saves_the_site_once_at_close() -> None:
    """Observatory's Apply also adds the site to the favorites; applying it
    live would save every half-typed name."""
    assert _in_cocoa(
        "TLiveSettings.Attach(ConfigObservatory, ConfigObservatory.Panel1,\n"
        "      ApplyConfigObservatory, ConfigObservatory.Button2Click);"
    )
    button2 = (ROOT / "skychart/pu_config_observatory.pas").read_text(encoding="latin-1")
    assert re.search(r"Button2Click.*?Button6Click\(nil\)", button2, re.S)


def test_tool_box_window_has_no_close_button() -> None:
    assert _in_cocoa("TLiveSettings.Attach(f_scriptconfig, f_scriptconfig.Panel1, nil);")
    lfm = (ROOT / "skychart/pu_scriptconfig.lfm").read_text(encoding="latin-1")
    panel = re.search(r"^  object Panel1: TPanel\n(.*?)^  end$", lfm, re.M | re.S)
    assert panel and re.findall(r"object (\w+): (\w+)", panel.group(1)) == [("Button1", "TButton")]


def test_setup_menu_items_hidden_on_macos() -> None:
    for item in (
        "MenuSaveConfigurationNow",
        "MenuConfig",
        "MenuResetChart",
        "N26",
        "N8",
        "N6",
    ):
        assert _in_cocoa(f"    {item}.Visible := False;"), item


def test_live_settings_unit_contract() -> None:
    assert (
        "cu_live_settings, cu_native_setup, cu_setup_calendar, cu_telescope_autoconnect, "
        "cu_telescope_menu, cu_server_window, cu_planet_info_native, "
        "cocoawsservice,{$endif}" in MAIN
    )
    # Hidden OK and Cancel must not answer Return and Escape.
    assert "Default := False;" in UNIT and "Cancel := False;" in UNIT
    # Labels show hover readouts, not settings.
    assert "TCustomLabel" not in UNIT and "TLabel" not in UNIT
    assert "Application.RemoveOnKeyDownBeforeHandler(@KeyDownBefore);" in UNIT
    assert '"$binary_root/live-settings" | grep -Ex "PASS: [0-9]+ live settings checks"' in CREDIT


def test_provenance_describes_the_change() -> None:
    assert "### Setup windows without OK, Apply and Cancel" in DOC
