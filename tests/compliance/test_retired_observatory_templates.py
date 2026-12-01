# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_live_discovery_and_user_horizons_replace_retired_samples() -> None:
    old_paths = {"data/indi/drivers.xml", "data/indi/readme.txt", "data/horizon/horizon_Geneve.txt"}
    assert old_paths.isdisjoint((ROOT / "tools/data.lst").read_text().splitlines())
    assert all(not (ROOT / "tools" / path).exists() for path in old_paths)
    client = (ROOT / "skychart/component/indiclient/indibaseclient.pas").read_bytes()
    mount = (ROOT / "skychart/pu_mount.pas").read_bytes()
    assert b"Send('<getProperties version=" in client
    assert b"MountIndiDevice.Items.Add(BaseDevice(indiclient.devices[i]).getDeviceName)" in mount
    guide = (ROOT / "docs/provenance/observatory-defaults.md").read_text()
    profile = (ROOT / "tools/data/horizon/example.txt").read_text()
    assert "0 0\n90 5\n180 0\n270 5" in guide and "0 0\n90 5\n180 0\n270 5" in profile
