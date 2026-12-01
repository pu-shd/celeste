# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_synapse_uses_the_rtl_for_os2_timezones() -> None:
    synapse = ROOT / "skychart/component/synapse"
    source = (synapse / "synautil.pas").read_text(encoding="latin-1")
    assert not (synapse / "tzutil.pas").exists()
    assert "TZUtil" not in source
    assert "{$IFDEF OS2}\n  Result := -SysUtils.GetLocalTimeOffset;" in source


def test_unshipped_polynomial_code_has_no_active_build_inputs() -> None:
    wcs = ROOT / "skychart/library/wcs"
    retired = ("polfit", "catutil", "imsetwcs")
    assert all(not (wcs / (name + ".c")).exists() for name in retired)
    for target in ("Makefile", "Makefile.win32", "Makefile.win64"):
        source = (wcs / target).read_text()
        assert not any(name + ".o" in source for name in retired)
