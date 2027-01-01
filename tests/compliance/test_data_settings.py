# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, Settings > Data takes over Chart > Update, Settings > Network
takes its proxy, and Settings > Sharing the SAMP page of Telescope Settings. They are app-wide,
set-once choices, not chart settings. Chart > Update and SAMP Settings stay
on other systems: the pages are hidden on macOS, not removed, so upstream
changes still merge and Linux keeps every page. The native tests check the
copying and saving, and the VM e2e drives the panes."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
SWIFT = (ROOT / "skychart/macos/Settings.swift").read_text(encoding="utf-8")
UPDATE = (ROOT / "skychart/macos/SetupUpdate.swift").read_text(encoding="utf-8")
CORE = (ROOT / "skychart/cu_data_settings.pas").read_text(encoding="utf-8")
UI = (ROOT / "skychart/cu_data_settings_ui.pas").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/cu_sparkle_updates.pas").read_text(encoding="utf-8")
DECLS = (ROOT / "skychart/cu_swift_settings.pas").read_text(encoding="utf-8")
NETWORK = (ROOT / "skychart/cu_network_settings.pas").read_text(encoding="utf-8")
PROGRESS = (ROOT / "skychart/cu_update_progress.pas").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")
DRIVER = (ROOT / "tests/vm-e2e/settings-driver.m").read_text(encoding="utf-8")

SAMP_KEYS = (
    "autoconnect",
    "subscribeCoord",
    "confirmCoord",
    "subscribeImage",
    "confirmImage",
    "keepImages",
    "subscribeTable",
    "confirmTable",
    "keepTables",
)


def _routine(source: str, name: str) -> str:
    start = source.index(f"procedure {name}")
    return source[start : source.index("\nend;", start)]


def _cocoa_blocks(source: str) -> list[str]:
    return re.findall(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", source, re.S)


def test_data_comes_after_appearance_and_before_network() -> None:
    assert "case general, appearance, data, network, sharing, updates, advanced" in SWIFT
    assert 'case .data: return "Data"' in SWIFT
    assert "SettingsDataPane = 2;" in BRIDGE
    assert "SettingsNetworkPane = 3;" in BRIDGE
    assert "SettingsSharingPane = 4;" in BRIDGE


def test_data_pane_reuses_the_update_pages_and_their_presets() -> None:
    """The pane lays out the hidden Chart > Update page, so its preset
    buttons and rules stay the page's own."""
    view = SWIFT[SWIFT.index("private struct DataSettingsContent") :]
    for page in ("ElementsPage", "SatellitesPage", "OnlinePicturesPage"):
        assert f"{page}(model: model)" in view
        assert f"\nstruct {page}: View" in UPDATE
    assert 'SetupToggle(model: model, name: "CheckBox1")' in view
    assert 'Button("Data Status…", action: settings.showDataStatus)' in view
    # Chart > Update keeps its four tabs, with its proxy, where it is shown.
    assert "ProxyControls(model: model)" in UPDATE[UPDATE.index("private struct ProxyPage") :]


def _view(name: str) -> str:
    view = SWIFT[SWIFT.index(f"private struct {name}") :]
    return view[: view.index("\n}\n")]


def test_network_holds_the_proxy_and_sharing_holds_samp() -> None:
    network = _view("NetworkSettingsView")
    assert "ProxyControls(model: data)" in network
    assert "SampSettings" not in network
    assert "SampSettings(model: model)" in _view("SharingSettingsView")
    samp = SWIFT[SWIFT.index("private struct SampSettings") :]
    for key in SAMP_KEYS:
        assert f'"{key}")' in samp, key
    assert ".disabled(!model.sampFlagAvailable(key))" in samp


def test_bridge_declares_each_new_message_on_both_sides() -> None:
    for message in ("sampFlag:", "sampFlagAvailable:", "setSampFlag:key:", "showDataStatus"):
        assert f"message '{message}'" in DECLS, message
        assert f"message '{message}'" in BRIDGE, message
    assert "message 'attachDataControls:'" in DECLS
    assert "@objc(attachDataControls:) func attachDataControls" in SWIFT
    assert "@objc(setSampFlag:key:) func setSampFlag" in SWIFT
    # Each time Settings opens, the page is read again from the running
    # configuration before the window shows.
    show = BRIDGE[BRIDGE.index("function ShowSwiftSettings") :]
    assert show.index("attachDataControls(") < show.index("SwiftSettingsWindow.showSettings")


def test_only_the_panes_fields_reach_the_running_configuration() -> None:
    """Chart > Update's Apply copied its whole configuration copy back, which
    would turn back settings changed in other panes since Settings opened."""
    sync = UI[UI.index("procedure TDataSettingsPage.Sync;") :]
    sync = sync[: sync.index("\nend;")]
    assert "CopyDataSettings(cmain, Main, cdss, f_getdss.cfgdss)" in sync
    assert "activateconfig" not in UI
    assert ".Assign(cmain)" not in UI
    assert "WriteDataSettings(Ini, Main, f_getdss.cfgdss)" in sync
    # The page is empty until it is first read: copying it back before that
    # emptied the running element lists, proxy and DSS servers (VM e2e).
    assert "if not FLoaded or" in sync
    reload = UI[UI.index("procedure TDataSettingsPage.Reload;") :]
    reload = reload[: reload.index("\nend;")]
    assert reload.index("Sync;") < reload.index("FLoaded := True;")
    copy = CORE[CORE.index("procedure CopyDataSettings") :]
    copy = copy[: copy.index("\nend;")]
    assert "OnlineDSSid" not in copy
    assert "ServerIP" not in copy


def test_main_form_links_the_panes_and_hides_chart_update_on_macos() -> None:
    blocks = "\n".join(_cocoa_blocks(MAIN))
    for line in (
        "DataSettings.Main := @cfgm;",
        "DataSettings.Save := SaveMainSetting;",
        "DataSettings.ShowDataStatus := MenuDataStatusClick;",
        "DataSettings.SampChanged := SampSettingsChanged;",
        "MenuInternetConfig.Visible := not NativeSetupLinked;",
    ):
        assert line in blocks, line
    # Hidden, not removed: other systems still open Chart > Update.
    assert "procedure Tf_main.SetupInternetPage(page: integer);" in MAIN
    assert "ShowNativeSetup(ConfigInternet, ConfigInternet.f_config_internet1, 'update');" in MAIN


def test_samp_settings_opens_settings_at_sharing_on_macos() -> None:
    click = _routine(MAIN, "Tf_main.MenuSAMPSetupClick")
    cocoa = _cocoa_blocks(click)
    assert cocoa and "if ShowSparkleSettingsPane(SettingsSharingPane) then" in cocoa[0]
    assert click.index("ShowSparkleSettingsPane") < click.index("SetupSystemPage(4);")
    changed = _routine(MAIN, "Tf_main.SampSettingsChanged")
    assert "samp.SampSubscribe(cfgm.SampSubscribeCoord" in changed


def test_samp_choices_are_saved_as_they_change() -> None:
    setter = UI[UI.index("procedure SetSampFlag") :]
    setter = setter[: setter.index("\nend;")]
    assert "DataSettings.Save(SampConfigKey(Key), BoolToStr(Value, '1', '0'))" in setter
    assert "DataSettings.SampChanged(nil)" in setter
    assert "NetworkSampHandlers.SetFlag := @SetSampFlag;" in UI
    assert "NetworkSampHandlers: TNetworkSampHandlers;" in NETWORK


def test_messages_name_settings_data() -> None:
    assert "'Add one in Settings > Data, then try again.'" in PROGRESS
    assert "Chart > Update" not in PROGRESS


def test_suites_cover_the_move() -> None:
    assert "tests/notices/data-settings.pas" in SUITE
    assert 'grep -Ex "PASS: [0-9]+ data settings checks"' in SUITE
    for check in (
        "settings.data.native",
        "settings.data.lists",
        "settings.data.menu_hidden",
        "settings.network.proxy",
        "settings.sharing.samp",
        "setup.samp.settings_sharing",
        "settings.data.kept",
        "settings.sharing.samp_kept",
        "settings.sharing.controls",
    ):
        assert f'@"{check}"' in DRIVER, check


def test_network_and_sharing_are_single_columns() -> None:
    """QA found the two-column Network pane unbalanced and twice as wide as
    the others; each pane is one column at the panes' width, with the proxy
    and FTP laid out as the other sections, without a divider."""
    for name in ("NetworkSettingsView", "SharingSettingsView"):
        view = _view(name)
        assert "HStack(alignment: .top" not in view, name
        assert "Divider()" not in view, name
        assert ".frame(width: SettingsPane.width, alignment: .leading)" in view, name
    proxy = UPDATE[UPDATE.index("struct ProxyControls") :]
    proxy = proxy[: proxy.index("\n}\n")]
    assert "Divider()" not in proxy
    assert 'SectionTitle(text: "Proxy")' in proxy
    assert 'SectionTitle(text: "FTP")' in proxy
    # Settings' labels end in no colon; SetupRow adds one.
    assert "SetupRow(" not in proxy


def test_data_lists_are_tables_with_add_remove_and_presets() -> None:
    """QA asked for proper lists: each URL list and the DSS servers are a
    table edited in place, with add and remove buttons below it and the page's presets in
    a pull-down menu that asks first before removing entries the user
    added. A removed DSS server is emptied, not shifted, so the server
    chosen in Chart > Pictures stays the same one."""
    editor = UPDATE[UPDATE.index("final class SetupListController") :]
    assert "NSTableView()" in editor
    assert "NSImage.addTemplateName" in editor and "NSImage.removeTemplateName" in editor
    assert "NSPopUpButton(frame: .zero, pullsDown: true)" in editor
    # A preset is looked at through the page's own button, then put back.
    looked = editor[editor.index("private func entries(of preset: String)") :]
    looked = looked[: looked.index("\n    }\n")]
    assert looked.index("snapshot()") < looked.index("press(preset)") < looked.index("restore(")
    choose = editor[editor.index("@objc func choosePreset") :]
    assert "!known.contains($0)" in choose
    assert "guard !own.isEmpty else" in choose
    assert "beginSheetModal(for: window)" in choose
    assert 'for column in 0..<2 { model.setCell(name, column, entry.place, "") }' in editor
    for list_name, presets in (
        ("CometUrlList", '["comdefault", "commpc", "comvanbuitenen"]'),
        ("AsteroidUrlList", '["astdefault", "astcdc", "astcdcneo", "mpcorb"]'),
        ("TLEUrlList", '["tlecelestrack", "tleinfo", "tlemanual"]'),
    ):
        assert f'list: "{list_name}",\n                presets: {presets})' in UPDATE
    assert 'source: .grid("DSSpictures"), presets: ["DefaultDSS"]' in UPDATE
    assert '@"settings.data.list_editing"' in DRIVER
