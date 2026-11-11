from __future__ import annotations

import json
from pathlib import Path

import pytest

from cartes import sbom
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file


@pytest.mark.parametrize("branded", [False, True])
def test_spdx_records_lock_data_and_link_evidence_without_approving_unknowns(
    tmp_path: Path, repo_root: Path, branded: bool, monkeypatch: pytest.MonkeyPatch
) -> None:
    candidate = tmp_path / "candidate"
    candidate.mkdir()
    (candidate / "skychart").write_bytes(b"synthetic compiled fixture")
    (candidate / "data").mkdir()
    data = candidate / "data/pending.txt"
    data.write_text("unknown rights fixture")
    known = candidate / "data/approved.txt"
    known.write_text("approved data fixture")
    provenance = {
        "schema_version": 1,
        "files": [
            {
                "path": "data/pending.txt",
                "sha256": sha256_file(data),
                "license": "NOASSERTION",
                "review": "pending",
            },
            {
                "path": "data/approved.txt",
                "sha256": sha256_file(known),
                "license": "LicenseRef-Test-Grant",
                "review": "approved",
            },
        ],
    }
    licenses = tmp_path / "licenses"
    licenses.mkdir()
    (licenses / "LicenseRef-Test-Grant.txt").write_text("Exact original fixture grant.")
    from cartes.linkmap import REQUIRED

    (licenses / "LicenseRef-NAIF-Kernels.txt").write_text("Original NAIF fixture terms.")
    report = {
        "result": "pass",
        "errors": [],
        "forbidden_files": [],
        "maps": [
            {
                "path": "/guest/build/" + name,
                "sha256": "a" * 64,
                "architecture": "arm64",
                "result": "pass",
                "objects": 12,
                "symbols": 30,
                "errors": [],
                "forbidden": [],
            }
            for name in REQUIRED
        ],
    }
    lock = json.loads((repo_root / "upstream.lock.json").read_text())
    toolchain = json.loads((repo_root / "toolchain.lock.json").read_text())
    source = next(s for s in lock["sources"] if s["name"] == "skychart")
    source["url"] = "https://github.com/pu-shd/namespace-fixture.git"
    from cartes import branding
    from tests.branding_fixtures import write_source

    identity = branding.load(write_source(tmp_path / "identity")) if branded else None
    if branded:
        from cartes import icons

        (candidate / icons.MANIFEST).write_text("synthetic manifest; validator mocked at boundary")
        art = candidate / "AppIcon.icns"
        art.write_bytes(b"synthetic validated owned artwork")
        monkeypatch.setattr(
            icons,
            "provenance",
            lambda _: {
                "AppIcon.icns": {
                    "path": "AppIcon.icns",
                    "sha256": sha256_file(art),
                    "review": "approved",
                    "license": "GPL-3.0-or-later",
                    "copyright": "2026 NavCeleste contributors",
                }
            },
        )
    document = sbom.generate(
        candidate,
        lock,
        toolchain,
        provenance,
        report,
        licenses,
        version="4.3-5054-c1",
        created="2026-11-09T00:00:00Z",
        product_identity=identity,
    )
    sbom.validate(document, repo_root)
    assert document["packages"][0]["name"] == (
        "Example Observatory" if branded else "SkyChart / Cartes du Ciel"
    )
    assert document["name"] == (
        ("Example Observatory" if branded else "SkyChart") + " candidate 4.3-5054-c1"
    )
    assert document["documentNamespace"].startswith(
        "https://github.com/pu-shd/namespace-fixture/sbom/4.3-5054-c1/"
    )
    files = {row["fileName"]: row for row in document["files"]}
    assert files["./data/pending.txt"]["licenseConcluded"] == "NOASSERTION"
    if branded:
        assert files["./AppIcon.icns"]["licenseConcluded"] == "GPL-3.0-or-later"
        assert files["./AppIcon.icns"]["copyrightText"] == "2026 NavCeleste contributors"
    assert files["./data/approved.txt"]["licenseConcluded"] == "LicenseRef-Test-Grant"
    assert files["./data/pending.txt"]["checksums"][0]["checksumValue"] == sha256_file(data)
    assert any(row["name"] == "openssl" for row in document["packages"])
    assert any("cdc.map" in row.get("comment", "") for row in document["packages"])
    assert any(
        row["extractedText"] == "Exact original fixture grant."
        for row in document["hasExtractedLicensingInfos"]
    )
    assert "/guest/" not in json.dumps(document) and str(tmp_path) not in json.dumps(document)
    broken = json.loads(json.dumps(document))
    broken["hasExtractedLicensingInfos"] = []
    with pytest.raises(IntegrityError, match="license reference"):
        sbom.validate(broken, repo_root)
    compiled = candidate / "skychart"
    compiled.write_bytes(b"changed signed fixture")
    final = sbom.generate(
        candidate,
        lock,
        toolchain,
        provenance,
        report,
        licenses,
        version="4.3-5054-c1",
        created="2026-11-09T00:00:00Z",
        kind="final",
    )
    sbom.validate(final, repo_root)
    assert final["documentNamespace"] != document["documentNamespace"]
    assert "final build" in final["packages"][0]["comment"]
    final_file = next(row for row in final["files"] if row["fileName"] == "./skychart")
    assert final_file["checksums"][0]["checksumValue"] == sha256_file(compiled)
    known.write_text("changed data bytes")
    with pytest.raises(IntegrityError, match="data missing or changed"):
        sbom.generate(
            candidate,
            lock,
            toolchain,
            provenance,
            report,
            licenses,
            version="4.3-5054-c1",
            created="2026-11-09T00:00:00Z",
        )
    known.write_text("approved data fixture")
    altered = json.loads(json.dumps(report))
    altered["maps"][0]["architecture"] = "x86_64"
    with pytest.raises(IntegrityError, match="arm64 link-map"):
        sbom.generate(
            candidate,
            lock,
            toolchain,
            provenance,
            altered,
            licenses,
            version="4.3-5054-c1",
            created="2026-11-09T00:00:00Z",
        )
    altered = json.loads(json.dumps(report))
    altered["maps"].pop()
    with pytest.raises(IntegrityError, match="complete arm64 link-map"):
        sbom.generate(
            candidate,
            lock,
            toolchain,
            provenance,
            altered,
            licenses,
            version="4.3-5054-c1",
            created="2026-11-09T00:00:00Z",
        )
    schema = tmp_path / "config/spdx-2.3.schema.json"
    schema.parent.mkdir()
    schema.write_bytes((repo_root / "config/spdx-2.3.schema.json").read_bytes() + b" ")
    with pytest.raises(IntegrityError, match="official SPDX schema changed"):
        sbom.validate(document, tmp_path)
    report["result"] = "fail"
    with pytest.raises(IntegrityError, match=r"link.map"):
        sbom.generate(
            candidate,
            lock,
            toolchain,
            provenance,
            report,
            licenses,
            version="4.3-5054-c1",
            created="2026-11-09T00:00:00Z",
        )
