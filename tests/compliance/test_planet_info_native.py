# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS, View > Solar System Information keeps Celeste's own picture and
puts a SwiftUI sidebar beside it, in place of the icon bar, the time bar drawn
in a paint box and the radio groups. The sidebar works the window's own
controls by name and presses hidden buttons that run the window's actions and
time-bar buttons, so these tests pin the names and numbers the two sides share.
Linux keeps the window as upstream has it: the time bar's click handler only
moved its body into NavButton."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKYCHART = ROOT / "skychart"


def source(name: str) -> str:
    return (SKYCHART / name).read_text(encoding="latin-1")


def constants(text: str, prefix: str) -> dict[str, int]:
    return {name: int(value) for name, value in re.findall(rf"\b({prefix}\w+)\s*=\s*(\d+);", text)}


def body(text: str, header: str) -> str:
    """The routine's implementation: the last match, past any declaration."""
    start = text.rindex(header)
    return text[start : text.index("\nend;", start)]


def test_view_list_follows_the_icon_bar_order() -> None:
    """The list's index is View_Index: a shifted action would show one body
    and name another."""
    native = source("cu_planet_info_native.pas")
    views = constants(source("pu_planetinfo.pas"), "View_")
    assert f"PlanetInfoViewCount = {views['View_Sim2'] + 1};" in native
    actions = re.findall(r"^\s*(\d+): Result := FForm\.(ac\w+);", native, re.M)
    expected = [
        "acPlanetsVisibility",
        "acSun",
        "acMercury",
        "acVenus",
        "acEarth",
        "acMars",
        "acJupiter",
        "acSaturn",
        "acUranus",
        "acNeptune",
        "acPluto",
        "acSim1",
    ]
    assert [int(i) for i, _ in actions] == list(range(len(expected)))
    assert [action for _, action in actions] == expected
    assert "else\n    Result := FForm.acSim2;" in native
    planetinfo = source("pu_planetinfo.pas")
    for action in [*expected, "acSim2"]:
        assert re.search(rf"^\s*{action}: TAction;", planetinfo, re.M), action


def test_a_view_without_an_icon_selects_nothing() -> None:
    """View_FreePlanet has no icon; setting the list past its end would raise."""
    sync = body(source("cu_planet_info_native.pas"), "procedure TPlanetInfoNative.Sync;")
    assert "FForm.View_Index >= PlanetInfoViewCount then\n      FView.ItemIndex := -1" in sync


def test_nav_buttons_match_the_time_bar_numbers() -> None:
    """Each hidden button's Tag is the NAV_ number NavButton acts on."""
    native = source("cu_planet_info_native.pas")
    nav = constants(source("pu_planetinfo.pas"), "NAV_")
    names = re.search(r"NavNames: array\[.*?\] of string =\s*\((.*?)\);", native, re.S)
    assert names
    order = re.findall(r"'(\w+)'", names.group(1))
    assert order == [
        "NavReset",
        "NavBack",
        "NavForward",
        "NavPlayBack",
        "NavPlay",
        "NavSlower",
        "NavFaster",
    ]
    assert [
        nav[n]
        for n in (
            "NAV_ResetTime",
            "NAV_StepPrev",
            "NAV_StepForward",
            "NAV_PlayPrev",
            "NAV_Play",
            "NAV_DecTimeSpeed",
            "NAV_IncTimeSpeed",
        )
    ] == list(range(len(order)))
    assert f"PlanetInfoNavCount = {len(order)};" in native
    assert "Button.Tag := i;" in native
    assert "FForm.NavButton(TComponent(Sender).Tag);" in native


def test_the_drawn_time_bar_still_works_on_linux() -> None:
    """A click on the paint box picks the button under the mouse and runs the
    same NavButton, which still refuses while the view follows the chart."""
    planetinfo = source("pu_planetinfo.pas")
    click = body(planetinfo, "procedure Tf_planetinfo.PaintBox2Click(")
    assert "NavButton(p.X div NAV_btnLen);" in click
    nav = body(planetinfo, "procedure Tf_planetinfo.NavButton(")
    assert "if ChartSync then exit;" in nav
    for name in ("NAV_ResetTime:", "NAV_Play:", "NAV_IncTimeSpeed:"):
        assert name in nav


def test_sidebar_names_are_the_windows_controls() -> None:
    """The sidebar finds controls by name; a renamed control would leave a
    blank row."""
    swift = (SKYCHART / "macos" / "PlanetInfoSidebar.swift").read_text()
    used = set(re.findall(r'(?:name|label|checked|items|choice|press)\(?:?\s*"?(\w+)"', swift))
    used |= set(re.findall(r'model\.\w+\("(\w+)"\)', swift))
    used |= set(re.findall(r'name: "(\w+)"', swift))
    used |= set(re.findall(r'shown\("(\w+)"\)', swift))
    used |= set(re.findall(r'nav\(\s*"(\w+)"', swift))
    native = source("cu_planet_info_native.pas")
    made = set(re.findall(r"MakeCheck\('(\w+)'\)", native))
    made |= {n + "Lit" for n in re.findall(r"'(Nav\w+)'", native) if not n.endswith("Lit")}
    made |= set(re.findall(r"'(Nav\w+)'", native)) | {"NativeView"}
    form = source("pu_planetinfo.pas")
    own = set(re.findall(r"^\s{4}(\w+): T\w+;", form, re.M))
    missing = sorted(n for n in used if n not in made and n not in own)
    assert not missing, missing
    for name in ("rgTarget", "rgOrigin", "cbLabels", "cbChartSync", "txtJDdx", "NavPlay"):
        assert name in used


def test_window_shows_the_sidebar_outside_kiosk_mode() -> None:
    main = source("pu_main.pas")
    page = body(main, "procedure Tf_main.PlanetInfoPage(")
    block = re.search(r"\{\$ifdef LCLCocoa\}(.*?)\{\$endif\}", page, re.S)
    shown = "if not cfgm.KioskMode then\n      ShowPlanetInfoNative(f_planetinfo);"
    assert block and shown in block.group(1)
    native = source("cu_planet_info_native.pas")
    show = body(native, "function ShowPlanetInfoNative(")
    assert "ShowNativePanel(Form, Result.Sidebar, 'planetinfo')" in show
    for hidden in (
        "Form.tbPlanets.Visible := False;",
        "Form.PanelTop.Visible := False;",
        "Form.PanelLeft.Visible := False;",
        "Form.cbIcons.Checked := False;",
    ):
        assert hidden in show
    # Without the Swift object the window stays as upstream draws it.
    assert show.index("if not NativeSetupLinked then") < show.index("Attach(Form)")


def test_swift_layout_is_registered_and_built() -> None:
    swift = (SKYCHART / "macos" / "NativeSetup.swift").read_text()
    assert re.search(
        r'case "planetinfo":\s*(?://[^\n]*\s*)?return NativeSetup\(\s*'
        r"model: model, content: AnyView\(PlanetInfoSidebar\(model: model\)\),\s*"
        r"refreshing: true\)",
        swift,
    )
    assert "macos/PlanetInfoSidebar.swift" in source("Makefile.in")
    for script in ("swift-settings.sh", "about-credit.sh"):
        assert "PlanetInfoSidebar.swift" in (ROOT / "scripts" / script).read_text(), script


def test_play_buttons_read_the_timer_not_the_drawn_highlight() -> None:
    """RefreshInfo sets the current button's bit while it draws and clears it
    after, so NAV_Bits never showed Play as on; the sidebar kept a Play symbol
    while time played. Play is on while the timer runs in its direction."""
    lit = body(source("pu_planetinfo.pas"), "function Tf_planetinfo.NavLit(")
    assert "(index = NAV_Play) or (index = NAV_PlayPrev)" in lit
    assert "MainTimer.Enabled and (not ChartSync) and (NAV_Current = index)" in lit
