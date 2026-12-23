# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, View > Server information is View > TCP/IP Server: the server's
own SwiftUI window (cu_server_window), named as Settings > Network names the
server, offered only while the server is turned on there, and without the
Info window's Close button. The item opened the shared Info window, titled
"Info", which did not say what server it meant. These checks keep the window
wired up and keep Linux on the Info window's page."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")
INFO = (ROOT / "skychart/pu_info.pas").read_text(encoding="latin-1")
UNIT = (ROOT / "skychart/cu_server_window.pas").read_text(encoding="utf-8")
LAYOUT = (ROOT / "skychart/macos/SetupServer.swift").read_text(encoding="utf-8")
BRIDGE = (ROOT / "skychart/macos/NativeSetup.swift").read_text(encoding="utf-8")
BUILD = (ROOT / "scripts/swift-settings.sh").read_text(encoding="utf-8")
MAKEFILE = (ROOT / "skychart/Makefile.in").read_text(encoding="utf-8")
SUITE = (ROOT / "scripts/about-credit.sh").read_text(encoding="utf-8")


def _procedure(text: str, header: str) -> str:
    body = text[text.index(header) :]
    return body[: body.index("\nend;") + 5]


def test_the_item_opens_the_server_window_on_macos_only() -> None:
    execute = _procedure(MAIN, "procedure Tf_main.ViewServerInfoExecute")
    cocoa = execute[execute.index("{$ifdef LCLCocoa}") : execute.index("{$endif}")]
    # pu_main is in Delphi mode, where a method is passed without @.
    assert "ShowServerWindow(Self, ServerState, KillTCPClient);" in cocoa
    assert "Exit;" in cocoa
    # Elsewhere the Info window's server page is shown, as upstream does.
    after = execute[execute.index("{$endif}") :]
    assert "f_info.setpage(0);" in after
    assert "f_info.serverinfo.Caption := f_main.serverinfo;" in after


def test_the_item_is_named_for_the_server() -> None:
    assert "rsTCPIPServerTitle = 'TCP/IP Server';" in UNIT
    lang = MAIN[MAIN.index("ViewServerInfo.Caption := accel + rsServerInform + Ellipsis;") :]
    lang = lang[: lang.index("{$endif}")]
    assert "ViewServerInfo.Caption := accel + rsTCPIPServerTitle + Ellipsis;" in lang
    assert "if NativeSetupLinked then" in lang


def test_the_item_is_offered_only_with_the_server_on() -> None:
    update = _procedure(MAIN, "procedure Tf_main.UpdateServerMenu")
    assert "ViewServerInfo.Enabled := ServerMenuAvailable(cfgm.AutostartServer);" in update
    # As the View menu opens, at launch, and as Settings turns it on or off.
    for header in (
        "procedure Tf_main.SubViewClick",
        "procedure Tf_main.NetworkSetServerEnabled",
    ):
        assert "UpdateServerMenu;" in _procedure(MAIN, header), header
    launch = MAIN[MAIN.index("WriteTrace('Start server');") :]
    assert "UpdateServerMenu;" in launch[:300]


def test_the_server_state_comes_from_the_daemon() -> None:
    state = _procedure(MAIN, "function Tf_main.ServerState")
    assert "Result.ConfiguredPort := cfgm.ServerIPport;" in state
    assert "if TCPDaemon = nil then" in state
    assert "Result.Port := ServerPort;" in state
    assert "TCPDaemon.TCPThrd[i].active_chart" in state
    socket = _procedure(MAIN, "procedure Tf_main.TCPShowSocket")
    assert "ServerPort := tcpport;" in socket


def test_the_window_has_no_close_button() -> None:
    # Command-W and the window's close button close it, as on any Mac window.
    assert "rsClose" not in UNIT
    assert "'Close'" not in UNIT
    assert "Close" not in LAYOUT.replace("closeWindow", "")


def test_every_control_the_layout_names_is_on_the_form() -> None:
    names = set(re.findall(r'model\.\w+\("([A-Za-z]\w*)"\)', LAYOUT))
    names |= set(re.findall(r'name: "([A-Za-z]\w*)"', LAYOUT))
    grid = re.search(r'private let grid = "(\w+)"', LAYOUT)
    assert grid is not None
    names.add(grid.group(1))
    made = set(re.findall(r"\.Name := '(\w+)';", UNIT))
    made |= set(re.findall(r"AddLabel\('(\w+)'", UNIT))
    assert names >= {"Running", "Status", "Note", "Empty", "Disconnect", "HelpButton", "Clients"}
    assert names - made == set()


def test_the_layout_is_registered_built_and_tested() -> None:
    case = BRIDGE[BRIDGE.index('case "tcpserver":') :]
    case = case[: case.index("case ", 10)]
    assert "ServerSetup(model: model)" in case
    assert "refreshing: true" in case
    assert "ShowNativeSetup(Self, Holder, 'tcpserver', rsTCPIPServerTitle, Self);" in UNIT
    assert '"$project_root/skychart/macos/SetupServer.swift"' in BUILD
    assert "macos/SetupServer.swift" in MAKEFILE
    assert '"$project_root/skychart/macos/SetupServer.swift"' in SUITE
    assert "tests/notices/server-window.pas" in SUITE


def test_the_info_window_keeps_its_server_page() -> None:
    # The page stays for Linux and for a build without the Swift object.
    assert "procedure Tf_info.Button2Click" in INFO
    assert "closeconnection.Caption := rsCloseConnect;" in INFO
