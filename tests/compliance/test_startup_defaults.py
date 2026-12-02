# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "skychart"


def source(name: str) -> str:
    return (ROOT / name).read_bytes().decode("latin-1")


def test_chart_automation_requires_a_saved_opt_in() -> None:
    main = source("pu_main.pas")
    assert "cfgm.AutostartServer := False;" in main
    assert "ReadBool(section, 'AutostartServerOptIn', False)" in main
    assert "WriteBool(section, 'AutostartServerOptIn', cfgm.AutostartServer)" in main
    assert "ReadBool(section, 'AutostartServer'," not in main
    assert "if cfgm.AutostartServer then" in main


def test_new_charts_do_not_start_the_external_renderer() -> None:
    main = source("pu_main.pas")
    assert "def_cfgplot.plaplot := 1;" in main
    plot = source("cu_plot.pas")
    constructor = plot.split("constructor TSplot.Create", 1)[1].split("\nend;", 1)[0]
    assert "InitXPlanetRender" not in constructor
    assert "GetXPlanetVersion" not in constructor
    body_render = plot.split("function TSplot.GetBodyImage", 1)[1]
    assert body_render.index("if NewScan then") < body_render.index("GetXPlanetVersion")


def test_explicit_planet_renderers_resolve_the_helper_version() -> None:
    assert "GetXplanet(GetXPlanetVersion," in source("fu_chart.pas")
    for name in ("cu_plot.pas", "pu_planetinfo.pas", "u_orbits.pas"):
        plain_render = source(name).rsplit("GetXplanet_Plain(", 1)[1]
        assert plain_render.lstrip().startswith("GetXPlanetVersion,")


def test_milky_way_uses_smooth_rendering_by_default() -> None:
    main = source("pu_main.pas")
    assert "def_cfgsc.ShowMilkyWay := True;" in main
    assert "def_cfgsc.LinemodeMilkyway := False;" in main
    assert "ReadBool(section, 'LinemodeMilkyway', csc.LinemodeMilkyway)" in main
