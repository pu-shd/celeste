# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_main_window_identity_and_companion_routes_are_central() -> None:
    main = (ROOT / "skychart/pu_main.pas").read_text()
    assert "Application.Title := ProductName" in main
    assert "Caption := ProductName" in main
    assert "'/Applications/' + ProductName" in main
    constants = (ROOT / "skychart/u_constant.pas").read_text()
    darwin = constants.split("{$ifdef darwin}", 1)[1].split("{$endif}", 1)[0]
    assert "VarObsBundleName" in darwin and "VarObsExecutable" in darwin
    assert "MainBundleName" in darwin and "MainExecutable" in darwin


def test_companion_applications_reference_the_same_identity_unit() -> None:
    varobs = (ROOT / "varobs/varobs.lpr").read_text()
    assert "cu_branding in '../skychart/cu_branding.pas'" in varobs
    assert "Application.Title := VarObsName" in varobs
    assert "VarForm.Caption := VarObsName" in varobs
    assert "pcobscaption := VarObsName" in varobs
    parameters = (ROOT / "varobs/u_param.pas").read_text()
    assert "software_version = VarObsName" in parameters
    catgen = (ROOT / "skychart/catgen.lpr").read_text()
    assert "Application.Title := CatGenName" in catgen
    assert "Caption := CatGenName" in (ROOT / "skychart/pu_catgen.pas").read_text(encoding="latin1")


def test_unix_companion_launch_uses_argv_instead_of_a_shell_command() -> None:
    main = (ROOT / "skychart/pu_main.pas").read_text()
    body = main.split("procedure Tf_main.MenuVariableStarClick", 1)[1].split("end;", 1)[0]
    assert "ExecFork(varobs)" in body
    assert "{$ifdef unix}" in body


def test_program_bootstrap_uses_central_product_title() -> None:
    bootstrap = (ROOT / "skychart/cdc.lpr").read_text()
    assert "cu_branding" in bootstrap
    assert "Application.Title := ProductName" in bootstrap
    assert "Application.Title:='Skychart'" not in bootstrap


def test_planet_image_renderer_uses_bundled_xplanet_on_macos() -> None:
    orbits = (ROOT / "skychart/u_orbits.pas").read_text()
    implementation = orbits.split("procedure GetXplanet_Plain", 2)[2]
    darwin = implementation.split("{$ifdef darwin}", 1)[1].split("{$endif}", 1)[0]
    assert "p.Executable:=MacXPlanetExecutable;" in darwin
