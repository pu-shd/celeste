# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_macos_update_menu_uses_sparkle_and_keeps_the_release_link() -> None:
    main = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin1")
    menu = main.split("procedure Tf_main.MenuUpdSoftClick", 1)[1].split("end;", 1)[0]
    assert "{$ifdef LCLCocoa}" in menu
    assert menu.index("CheckForSparkleUpdates") < menu.index("ExecuteFile(ProductReleasesURL)")
    first_show = main.split("procedure Tf_main.FormShow", 1)[1].split(
        "procedure Tf_main.InitTimerTimer", 1
    )[0]
    assert "StartSparkleUpdates" in first_show


def test_cocoa_application_menu_has_about_updates_and_settings() -> None:
    main = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin1")
    menu = main.split("MacMenu := TMenuItem.Create(Self);", 1)[1].split("{$endif}", 1)[0]
    assert "MacItem.Caption := 'About ' + ProductName;" in menu
    assert "MacItem.OnClick := HelpAbout1Execute;" in menu
    assert "MacItem.Caption := rsCheckForUpdates + Ellipsis;" in menu
    assert "MacItem.OnClick := MenuUpdSoftClick;" in menu
    assert "MacItem.Caption := 'Settings' + Ellipsis;" in menu
    assert "Menus.ShortCut(VK_OEM_COMMA, [ssMeta])" in menu
    assert "CocoaConfigMenu.appMenu.customMenus := MacMenu;" in menu


def test_settings_use_the_native_sparkle_preference() -> None:
    sparkle = (ROOT / "skychart/cu_sparkle_updates.pas").read_text()
    assert "SettingsClass.makeWithActions(SettingsTarget," in sparkle
    assert "NSClassFromString(NSStr('CDCSettingsWindow'))" in sparkle
    assert "if ShowSwiftSettings then Exit;" in sparkle
    assert "Updater.automaticallyChecksForUpdates" in sparkle
    assert "Controller.updater.setAutomaticallyChecksForUpdates(Value)" in sparkle
    assert "SetAutomaticUpdateDownloads(Value)" in sparkle


def test_release_settings_window_hosts_a_swiftui_form() -> None:
    settings = ROOT / "skychart/macos/Settings.swift"
    assert settings.is_file()
    swift = settings.read_text()
    assert "NSHostingController" in swift
    assert "MenuPickerStyle()" in swift
    makefile = (ROOT / "skychart/Makefile.in").read_text()
    assert "swift-settings.sh" in makefile


def test_appearance_label_stays_on_one_line_beside_its_popup() -> None:
    """A Form squeezed the label once the popup was sized to fit, wrapping it."""
    swift = (ROOT / "skychart/macos/Settings.swift").read_text()
    pane = swift[swift.index("private struct AppearanceSettingsView") :]
    pane = pane[: pane.index("\n}\n")]
    assert "Form {" not in pane
    assert "HStack(alignment: .firstTextBaseline" in pane
    assert "Text(appearanceLabel)\n                .fixedSize()" in pane
    assert ".labelsHidden()" in pane


def test_settings_separate_software_updates_from_appearance() -> None:
    swift = (ROOT / "skychart/macos/Settings.swift").read_text()
    # Safari-style panes along the top: General, Appearance, Data, Network,
    # Sharing, then Updates.
    assert "case general, appearance, data, network, sharing, updates" in swift
    assert "tabViewController.tabStyle = .toolbar" in swift
    assert "toolbarStyle = .preference" in swift
    updates = swift[swift.index("private struct UpdatesSettingsView") :]
    assert 'Text("Software Updates")\n                .font(.headline)' in updates
    assert ".accessibilityAddTraits(.isHeader)" in updates
    general = swift[swift.index("private struct GeneralSettingsView") :]
    assert '"Native Keyboard Shortcuts"' in general
    assert '"Prompt for save on exit"' in general


def test_settings_button_and_download_use_the_sparkle_update_result() -> None:
    sparkle = (ROOT / "skychart/cu_sparkle_updates.pas").read_text()
    assert "procedure TSparkleSettingsTarget.checkForUpdates;" in sparkle
    assert "if not CheckForSparkleUpdates then" in sparkle
    assert "message 'updater:didFindValidUpdate:'" in sparkle
    assert "QueueUpdateDownload(StrPas(Version.UTF8String))" in sparkle


def test_help_release_notes_link_uses_the_installed_version() -> None:
    main = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin1")
    handler = main.split("procedure Tf_main.MenuReleaseNotesClick", 1)[1].split("end;", 1)[0]
    branding = (ROOT / "skychart/cu_branding.pas").read_text()
    assert "ExecuteFile(ProductReleaseNotesURL)" in handler
    assert "ProductReleasesURL + '/tag/v' + ProductVersion" in branding


def test_releases_refresh_the_packaging_branch_pages_workflow() -> None:
    workflow = (ROOT / ".github/workflows/pages.yml").read_text()
    assert "types: [published, edited, deleted, unpublished]" in workflow
    assert 'gh workflow run pages.yml --repo "$GITHUB_REPOSITORY" --ref packaging' in workflow
