# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, Telescope > Connect telescope is Telescope Connection, a SwiftUI
window over the hidden Lazarus form (pu_mount), and Connect automatically on
startup is offered only for a telescope setup that has connected, in that
window and in Settings > General. These checks keep the layout and the form
in step, keep a never-connected telescope from connecting at startup, and
keep the change out of Linux and upstream."""

from __future__ import annotations

import hashlib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
MOUNT = (ROOT / "skychart/pu_mount.pas").read_text(encoding="latin-1")
FORM = (ROOT / "skychart/pu_mount.lfm").read_text(encoding="latin-1")
LAYOUT = (ROOT / "skychart/macos/SetupTelescopeConnection.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
SETTINGS = (ROOT / "skychart/macos/Settings.swift").read_text(encoding="utf-8")
SWIFT_SETTINGS = (ROOT / "skychart/cu_swift_settings.pas").read_text(encoding="utf-8")
SPARKLE = (ROOT / "skychart/cu_sparkle_updates.pas").read_text(encoding="utf-8")
UNIT = (ROOT / "skychart/cu_native_setup.pas").read_text(encoding="utf-8")
AUTOCONNECT = (ROOT / "skychart/cu_telescope_autoconnect.pas").read_text(encoding="utf-8")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")

# The upstream form, as merged, before the macOS edits.
UPSTREAM_MOUNT_BLOB = "541b5adb356306da1fcd3ab066135b41affbdf30"
UPSTREAM_MOUNT_TEXT = "e5b08552710987c6a47b72ad9f055c0236aa4bb0aeb1cca557aab95a99b5a212"

OBJECTS = set(re.findall(r"^\s*object (\w+): T\w+", FORM, re.M))
# Captions the form adds for the layout, which has no control for them.
CAPTIONS = set(re.findall(r"AddCaption\('(\w+)'", MOUNT))


def test_every_control_the_layout_names_is_on_the_form() -> None:
    names = set(re.findall(r'(?:name|label|value): "([A-Za-z]\w*)"', LAYOUT))
    names |= set(re.findall(r'model\.\w+\("([A-Za-z]\w*)"', LAYOUT))
    assert len(names) >= 40
    assert names - OBJECTS - CAPTIONS == set()
    assert CAPTIONS == {
        "StatusConnected",
        "StatusDisconnected",
        "HandpadTitle",
        "HandpadNote",
        "FlipTitle",
    }


def test_the_layout_is_registered_and_refreshes() -> None:
    case = BRIDGE[BRIDGE.index('case "telescopeconnection":') :]
    case = case[: case.index("case ", 10) if "case " in case[10:] else len(case)]
    assert "TelescopeConnectionSetup(model: model)" in case
    assert "refreshing: true" in case
    assert "skychart/macos/SetupTelescopeConnection.swift" in BUILD
    assert "macos/SetupTelescopeConnection.swift" in MAKEFILE
    assert "skychart/macos/SetupTelescopeConnection.swift" in SUITE


def test_the_form_hosts_its_own_controls_by_name() -> None:
    assert (
        "ShowNativeSetup(Self, Holder, 'telescopeconnection', rsTelescopeConnection, Self);"
        in MOUNT
    )
    assert "rsTelescopeConnection = 'Telescope Connection';" in UNIT
    # Without the Swift object the Lazarus layout stays.
    show = MOUNT[MOUNT.index("procedure Tpop_scope.ShowNative;") :]
    assert show.index("if not NativeSetupLinked then") < show.index("TPanel.Create(Self)")


def test_the_menu_item_is_named_as_its_window() -> None:
    assert "telescopeConnect.Caption := accel + rsTelescopeConnection + Ellipsis;" in MAIN


def test_only_a_setup_that_connected_connects_at_startup() -> None:
    assert (
        "if {$ifdef LCLCocoa}AutoconnectAtStartup(sc.cfgsc)"
        "{$else}sc.cfgsc.TelescopeAutoconnect{$endif} then" in MAIN
    )
    assert "LoadConnectedTelescope(ReadString(section, ConnectedTelescopeKey, ''));" in MAIN
    assert "SaveMainSetting(ConnectedTelescopeKey, ConnectedTelescope);" in MAIN
    # A connection remembers the setup, and the box follows it.
    connected = MOUNT[MOUNT.index("devConnected:  begin") : MOUNT.index("devConnecting:")]
    assert "TelescopeConnected(csc);" in connected
    assert "ShowAutoconnect(cbAutoconnect, csc);" in connected
    assert "Application.AddOnIdleHandler(@AutoconnectIdle);" in MOUNT
    assert "Application.RemoveOnIdleHandler(@AutoconnectIdle);" in MOUNT
    # A manual mount names no setup.
    assert "if (Config = nil) or Config.ManualTelescope then" in AUTOCONNECT


def test_settings_general_offers_the_option_only_when_ready() -> None:
    assert 'title: "Connect telescope automatically on startup"' in SETTINGS
    assert ".disabled(!model.telescopeAutoconnectAvailable)" in SETTINGS
    for message in (
        "telescopeAutoconnectAvailable",
        "telescopeAutoconnect",
        "setTelescopeAutoconnect:",
    ):
        # Declared in the protocol and the model, and answered by the target.
        assert SWIFT_SETTINGS.count(f"message '{message}'") == 2
        assert SPARKLE.count(f"message '{message}'") == 1
    assert "if Value and not StartupAutoconnectAvailable then" in AUTOCONNECT
    keep = MAIN[MAIN.index("procedure Tf_main.SetTelescopeAutoconnect") :]
    keep = keep[: keep.index("\nend;\n")]
    assert "SaveMainSetting('TelescopeAutoconnect'" in keep
    for form in ("ConfigSystem", "ConfigTime", "ConfigDisplay", "ConfigCalendar"):
        assert f"if {form} <> nil then Keep(" in keep


def _without_cocoa(source: str) -> str:
    """The source as other systems compile it: LCLCocoa blocks taken out."""
    source = re.sub(
        r"\{\$ifdef LCLCocoa\}(.*?)\{\$else\}(.*?)\{\$endif\}", r"\2", source, flags=re.S
    )
    source = re.sub(r"[ \t]*\{\$ifdef LCLCocoa\}.*?\{\$endif\}\n?", "", source, flags=re.S)
    return source


def test_the_form_is_upstream_off_macos() -> None:
    """Without its LCLCocoa blocks pu_mount.pas is the upstream form, blob
    {UPSTREAM_MOUNT_BLOB}, whose text, blank lines collapsed, hashes so."""
    ours = _without_cocoa(MOUNT).replace("Spin\n;", "Spin;")
    # Taking out a block between two procedures leaves their blank lines.
    ours = re.sub(r"\n{3,}", "\n\n", ours)
    assert hashlib.sha256(ours.encode("latin-1")).hexdigest() == UPSTREAM_MOUNT_TEXT


def test_every_control_the_layout_shows_has_a_caption() -> None:
    """The Alt-Az checkbox and the handpad's stop button have no caption on
    the upstream form, so the SwiftUI window showed an unlabelled checkbox
    and a blank button. The macOS block gives them translated captions."""
    native = MOUNT[MOUNT.index("procedure Tpop_scope.ShowNative") :]
    native = native[: native.index("ShowNativeSetup(")]
    assert "ShowAltAz.Caption := rsAltAzCoordin;" in native
    assert "ArrowStop.Caption := rsStop;" in native


def test_a_refreshing_window_fits_its_content() -> None:
    """The window took its height once, from the first fitting size, so a
    shorter page (INDI rather than Alpaca) sat centred in empty space. A
    refreshing layout refits the window as its content changes, keeping its
    top-left corner where it was."""
    tick = BRIDGE[BRIDGE.index("@objc private func tick()") :]
    tick = tick[: tick.index("\n    }\n")]
    assert "fit()" in tick
    fit = BRIDGE[BRIDGE.index("private func fit()") :]
    fit = fit[: fit.index("\n    }\n")]
    assert "hosting.fittingSize" in fit
    # Resizing the Cocoa window alone left Lazarus's content view, and the
    # layout in it, at the old size: the form itself is resized.
    assert "model.controls.fit(width:" in fit
    assert "setFrame" not in fit
    # Lazarus's content view does not autoresize its subviews, so the layout
    # is sized to it again; without that it stayed centred at its old height.
    assert "hosting.frame = superview.bounds" in fit
    assert "Setup.FControls.OnFit := @Setup.FitForm;" in UNIT
    form_fit = UNIT[UNIT.index("procedure TNativeSetup.FitForm") :]
    form_fit = form_fit[: form_fit.index("\nend;")]
    assert "FForm.ClientHeight := Height;" in form_fit


def test_the_alpaca_rows_fit_the_window() -> None:
    """The discovery row ran past the window's right margin."""
    assert 'SetupPopup(model: model, name: "AlpacaMountList", maxWidth: 180)' in LAYOUT
