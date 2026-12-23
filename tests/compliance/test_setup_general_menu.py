# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, Setup > General is left with Telescope and SAMP: the rest moved
to Settings, and its General page, left empty, is hidden. Telescope >
Telescope Settings and SAMP Settings open those pages, so the menu item is
hidden there. Its action, the window and the item stay for other systems
and upstream merges."""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
FORM = (ROOT / "skychart/pu_main.lfm").read_text(encoding="latin-1")
DRIVER = (ROOT / "tests/vm-e2e/settings-driver.m").read_text(encoding="utf-8")


def test_setup_general_item_is_hidden_on_macos_only() -> None:
    hide = MAIN.index("MenuGeneralConfig.Visible := False;")
    block = MAIN.rindex("{$ifdef LCLCocoa}", 0, hide)
    assert "{$endif}" not in MAIN[block:hide]


def test_the_item_action_and_other_ways_in_are_kept() -> None:
    assert "object MenuGeneralConfig: TMenuItem\n        Action = SetupSystem" in FORM
    assert "SetupSystem.Visible" not in MAIN
    assert "SetupSystemPage(1);" in MAIN  # Telescope > Telescope settings
    assert "SetupSystemPage(4);" in MAIN  # SAMP setup


def test_vm_check_covers_the_hidden_item() -> None:
    assert '@"setup.general.menu_hidden"' in DRIVER
    assert 'OpenMenuItem(nil, @"Telescope Settings")' in DRIVER
    assert 'OpenMenuItem(nil, @"SAMP Settings")' in DRIVER
    assert 'OpenMenuItem(@"Setup", @"General")' not in DRIVER
