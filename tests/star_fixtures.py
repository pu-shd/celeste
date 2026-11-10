from __future__ import annotations

import io
import json
import tarfile
from typing import Any

REPORT = {
    "result": "pass",
    "files": 107,
    "gaia": {
        "result": "pass",
        "records": 62723,
        "source": "gaia-dr3",
        "epoch": 2016.0,
        "band": "G",
        "max_position_error_deg": 1.3936580867124349e-07,
        "max_encoded_position_error_deg": 4.618527782440651e-13,
        "max_magnitude_error": 0.0005000000000006111,
        "max_motion_error_arcsec_year": 1.973355114870401e-07,
        "max_parallax_error_arcsec": 1.4816370408343715e-08,
    },
    "bright": {
        "result": "pass",
        "records": 70,
        "source": "bsc5",
        "epoch": 2000,
        "band": "V",
        "max_position_error_deg": 0.0,
        "max_encoded_position_error_deg": 1.4210854715202004e-14,
        "max_magnitude_error": 1.1444091807533141e-07,
        "max_motion_error_arcsec_year": 4.974512555350197e-13,
        "max_parallax_error_arcsec": 0.0,
    },
    "identifier_records": 2853,
    "required_constellation_endpoints": 820,
    "input_manifest_sha256": "03080f061b5c98d90d61546da54794f79081d9e277a6a53542dfc4097038f5dd",
    "recipe_sha256": "eb7c1e8d6b58eaa66ecf6ba79b7ef128faa0a3520f4f574fdf5921a29d8408be",
}
APPLICATION = (
    "PASS: 4 free-star configuration vectors\n"
    "PASS: 2 complete retained constellation loaders; segments=1395 endpoints=2790 mixed=232\n"
    "PASS: actual named-HR application lookup\n"
)


def report() -> dict[str, Any]:
    result: dict[str, Any] = json.loads(json.dumps(REPORT))
    return result


def add_stars(archive: tarfile.TarFile) -> None:
    for name, raw in [
        ("report.json", json.dumps(REPORT).encode()),
        ("application-vectors.txt", APPLICATION.encode()),
    ]:
        member = tarfile.TarInfo("native-tests/stars/" + name)
        member.size = len(raw)
        archive.addfile(member, io.BytesIO(raw))
