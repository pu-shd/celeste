# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""macOS Settings takes over the language, the Simbad & Vizier mirror and the
TCP/IP server from Setup. Setup hides them on macOS only, so upstream changes
still merge and Linux keeps every page; the native tests drive the panes."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SYSTEM = (ROOT / "skychart/fu_config_system.pas").read_text(encoding="latin-1")
SYSTEM_FORM = (ROOT / "skychart/fu_config_system.lfm").read_text(encoding="latin-1")
CONFIG = (ROOT / "skychart/pu_config.pas").read_text(encoding="latin-1")
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
SWIFT = (ROOT / "skychart/macos/Settings.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/cu_sparkle_updates.pas").read_text(encoding="utf-8")
DECLS = (ROOT / "skychart/cu_swift_settings.pas").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

MESSAGES = (
    "languageNames",
    "languageSelection",
    "setLanguageSelection:",
    "mirrorNames",
    "mirrorSelection",
    "setMirrorSelection:",
    "serverEnabled",
    "setServerEnabled:",
    "serverAddress",
    "useServerAddress:",
    "serverPort",
    "useServerPort:",
    "serverCoordinates",
    "setServerCoordinates:",
)


def _routine(text: str, name: str) -> str:
    body = text[text.index("\nimplementation") :]
    match = re.search(rf"\n(?:procedure|function) {re.escape(name)}\b.*?\nend;\n", body, re.S)
    assert match, name
    return match.group(0)


def _darwin(text: str) -> str:
    start = text.index("{$ifdef darwin}")
    return text[start : text.index("{$endif}", start)]


def test_setup_general_hides_the_moved_pages_on_macos_only() -> None:
    """Setup > General showed the Language and Server tabs and the mirror box;
    on macOS Settings holds them, so Setup hides them there and nowhere else."""
    darwin = _darwin(_routine(SYSTEM, "Tf_config_system.Init"))
    for line in (
        "Page1.TabVisible := False;",
        "Page4.TabVisible := False;",
        "GroupBox4.Visible := False;",
        # The General page is hidden too once its groups moved, so a hidden
        # page falls back to Telescope.
        "PageControl1.ActivePage := Page2;",
    ):
        assert line in darwin
    outside = _routine(SYSTEM, "Tf_config_system.Init").replace(darwin, "")
    assert "TabVisible" not in outside and "GroupBox4" not in outside


def test_moved_setup_controls_are_kept_for_other_systems() -> None:
    """Hiding, not removing, keeps upstream merges clean and Linux complete."""
    for name in ("Page1: TTabSheet", "Page4: TTabSheet", "GroupBox4: TGroupBox"):
        assert f"object {name}" in SYSTEM_FORM
    for name in ("LanguageList", "ServerList", "UseIPserver", "ipaddr", "ipport"):
        assert f"object {name}:" in SYSTEM_FORM
    assert "procedure Tf_config_system.ShowLanguage;" in SYSTEM
    assert "procedure Tf_config_system.ShowServer;" in SYSTEM


def test_all_configuration_hides_the_nodes_and_navigates_shown_pages() -> None:
    lang = _routine(CONFIG, "Tf_config.SetLang")
    assert "HideMovedSetupPages(TreeView1);" in _darwin(lang)
    # After the last caption, so the numbering is redone every time.
    assert lang.index("rsGraphs") < lang.index("HideMovedSetupPages")
    assert "ShownSetupNode(Treeview1.items[cmain.configpage], True)" in CONFIG
    assert "ShownSetupNode(node, True)" in _routine(CONFIG, "Tf_config.TreeView1Change")
    assert "ShownSetupNode(Treeview1.selected.GetNext, True)" in _routine(
        CONFIG, "Tf_config.nextClick"
    )
    assert "ShownSetupNode(Treeview1.selected.GetPrev, False)" in _routine(
        CONFIG, "Tf_config.previousClick"
    )


def test_settings_has_a_network_pane_and_a_language_menu() -> None:
    assert "case general, appearance, data, network, sharing, updates, advanced" in SWIFT
    assert 'case .network: return "Network"' in SWIFT
    assert 'case .sharing: return "Sharing"' in SWIFT
    view = SWIFT[SWIFT.index("private struct NetworkSettingsView") :]
    view = view[: view.index("\n}\n")]
    assert 'Text("Simbad & Vizier Mirror")' in view
    assert '"settings.network.mirror"' in view
    # The server is one of the ways other programs reach Celeste: Sharing.
    sharing = SWIFT[SWIFT.index("private struct SharingSettingsView") :]
    sharing = sharing[: sharing.index("\n}\n")]
    assert 'Text("TCP/IP Server")' in sharing
    for identifier in ("server", "address", "port", "coordinates"):
        assert f'"settings.sharing.{identifier}"' in sharing
    general = SWIFT[SWIFT.index("private struct GeneralSettingsView") :]
    assert '"settings.general.language"' in general[: general.index("private enum")]


def test_bridge_declares_every_new_message_on_both_sides() -> None:
    """A message missing from the Pascal protocol, model or target fails at
    run time only, when Swift sends it."""
    for message in MESSAGES:
        assert DECLS.count(f"message '{message}'") == 2, message
        assert BRIDGE.count(f"message '{message}'") == 1, message


def test_main_form_wires_and_clears_the_handlers() -> None:
    for field in ("Folder", "SystemLanguage", "Language", "UseLanguage"):
        assert f"LanguageSettings.{field} := " in MAIN
    for field in (
        "MirrorNames",
        "Mirror",
        "SetMirror",
        "ServerEnabled",
        "SetServerEnabled",
        "ServerAddress",
        "SetServerAddress",
        "ServerPort",
        "SetServerPort",
        "ServerCoordinates",
        "SetServerCoordinates",
    ):
        assert f"NetworkSettings.{field} := " in MAIN
    destroy = _routine(MAIN, "Tf_main.FormDestroy")
    assert "ClearLanguageSettings;" in destroy and "ClearNetworkSettings;" in destroy
    # Server settings are saved under the keys startup reads.
    for key in ("SesameUrlNum", "AutostartServerOptIn", "ServerIPaddr", "ServerIPport"):
        assert f"SaveMainSetting('{key}'" in MAIN
        assert f"(section, '{key}'" in MAIN, key


def test_native_suite_runs_the_new_checks() -> None:
    assert 'grep -Ex "PASS: [0-9]+ setup page checks"' in SUITE
    assert "tests/notices/setup-pages.pas" in SUITE


def test_vm_end_to_end_check_covers_restart_and_the_new_panes() -> None:
    """The VM check is the only one that works the real app's Settings and
    restart; keep it covering what moved and the restart path."""
    driver = (ROOT / "tests/vm-e2e/settings-driver.m").read_text(encoding="utf-8")
    harness = (ROOT / "tests/vm-e2e/settings-e2e.zsh").read_text(encoding="utf-8")
    for check in (
        # One SwiftUI window with no tabs: Language and Server are gone.
        "setup.telescope.native",
        "settings.panes",
        "settings.network.mirror_kept",
        "restart.confirmation",
    ):
        assert f'@"{check}"' in driver, check
    for check in ("restart.quit", "restart.new_process", "restart.choice_kept"):
        assert check in harness, check
    # dyld drops DYLD_* when it starts a protected binary such as nohup.
    launch = harness[harness.index('DYLD_INSERT_LIBRARIES="$W/settings-driver.dylib"') :]
    assert launch.splitlines()[1].strip().startswith('"$EXE"')
