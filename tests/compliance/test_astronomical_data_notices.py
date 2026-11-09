# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import json
from pathlib import Path

from tools.compliance.data_provenance import DATA_LICENSES
from tools.compliance.scan_policy import APPROVED

ROOT = Path(__file__).resolve().parents[2]


def test_archived_mpc_and_eclipse_grants_are_data_only_and_attributed() -> None:
    licenses = {"LicenseRef-MPC-Data", "LicenseRef-Espenak-Reproduction"}
    assert licenses <= DATA_LICENSES
    assert licenses.isdisjoint(APPROVED)
    rows = {r["path"]: r for r in json.loads((ROOT / "data/PROVENANCE.json").read_text())["files"]}
    for path, license_id in [
        ("data/sample/MPCsample.dat", "LicenseRef-MPC-Data"),
        ("data/eclipses/5MKLEcatalog.txt", "LicenseRef-Espenak-Reproduction"),
        ("data/eclipses/5MKSEcatalog.txt", "LicenseRef-Espenak-Reproduction"),
    ]:
        assert rows[path]["review"] == "approved"
        assert rows[path]["license"] == license_id
    notice = (ROOT / "NOTICES.txt").read_text()
    assert "Eclipse Predictions by Fred Espenak, NASA's GSFC" in notice
    assert "Jean Meeus" in notice and "Minor Planet Center" in notice
    assert "https://minorplanetcenter.net/iau/MPCORB.html" in notice
    assert (
        "Software programs may include this datafile amongst their datasets"
        in (ROOT / "tools/data/sample/MPCsample.dat").read_text()
    )
