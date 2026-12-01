# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_retired_build_and_data_tools_have_supported_alternatives() -> None:
    for directory in (
        "tools/cat/xhip",
        "tools/Lazarus_Patch",
        "tools/sac_images",
        "tools/web/geoip",
    ):
        assert not (ROOT / directory).exists(), directory
    for source in (
        "skychart/pu_getdss.pas",
        "skychart/cu_hipparcos.pas",
        "data/optional/hipparcos.json",
        "data/sources/geonames/snapshot.json",
        "skychart/pu_scriptengine.pas",
    ):
        assert (ROOT / source).is_file(), source
    script_engine = (ROOT / "skychart/pu_scriptengine.pas").read_text()
    assert "uPSComponent_COM" in script_engine
    assert "Lazarus_Patch" not in script_engine
