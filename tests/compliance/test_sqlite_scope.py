# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_zeos_mysql_backend_is_removed() -> None:
    component = ROOT / "skychart/component/libsql"
    assert not (component / "libmysql.pas").exists()
    assert not (component / "pasmysql.pas").exists()
    for path in component.glob("*.pas"):
        text = path.read_bytes().decode("latin1").lower()
        assert "pasmysql" not in text, path
        assert "tmydb.create" not in text, path
        assert "[tmydb," not in text, path


def test_explicit_gpl_fork_notice_keeps_original_grant() -> None:
    notice = (ROOT / "NOTICES.txt").read_text()
    assert "libsql" in notice and "GPL-3.0-or-later" in notice
    assert "9a" in notice and "Rene Tegel" in notice
    original = ROOT / "skychart/component/libsql/ModifiedArtisticLicense.txt"
    assert "Forks of this package are allowed to change licensing type" in original.read_text()


def test_database_acceptance_uses_actual_application_api() -> None:
    source = (ROOT / "tests/sqlite/vectors.pas").read_text()
    for operation in (
        "TCDCdb.Create",
        "App.CheckDB",
        "App.UpdateCity",
        "App.GetCityLoc",
        "App.DeleteCity",
        "App.AddCom",
        "App.GetComElem",
        "Raw.Rollback",
    ):
        assert operation in source
    assert "PASS: SQLite application suite checks=" in source


def test_database_harness_is_mandatory_in_native_and_linux_builds() -> None:
    makefile = (ROOT / "skychart/Makefile.in").read_text()
    assert "all: sqlite-check" in makefile
    assert "./scripts/sqlite-vectors.sh" in makefile
    script = (ROOT / "scripts/sqlite-vectors.sh").read_text()
    assert "kern.hv_vmm_present" in script
    assert "NAVCELESTE_COMPILE_CONTAINER" in script
    assert "xvfb-run" in script


def test_explicit_linux_compile_targets_still_run_application_database_suite() -> None:
    driver = (ROOT / "scripts/compile.sh").read_text()
    assert "make -C skychart cdc catgen" in driver
    assert "./scripts/sqlite-vectors.sh" in driver
