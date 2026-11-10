# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_profile_import_has_a_separate_unit_and_mandatory_native_vectors() -> None:
    unit = ROOT / "skychart/cu_profileimport.pas"
    assert unit.is_file()
    source = unit.read_text()
    assert "function ProfileImportNeeded(" in source
    assert "function ImportPreviousProfile(" in source
    assert (
        "tests/profileimport/profile-vectors.pas" in (ROOT / "scripts/about-credit.sh").read_text()
    )


def test_default_mac_profile_identity_and_import_offer_precede_configuration_read() -> None:
    constants = (ROOT / "skychart/u_constant.pas").read_bytes().decode("latin1")
    assert (
        "DefaultPrivateDir = '~/Library/Application Support/' + ProductDataDirectoryName;"
        in constants
    )
    main = (ROOT / "skychart/pu_main.pas").read_bytes().decode("latin1")
    begin = main.index("procedure Tf_main.GetAppDir")
    finish = main.index("procedure", begin + 12)
    method = main[begin:finish]
    assert method.index("OfferPreviousProfileImport(") < method.index("if fileexists(configfile)")
    assert "(ForceConfig = '') and (ForceUserDir = '')" in method
