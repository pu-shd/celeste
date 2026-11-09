# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[2]


def test_complete_image_policy_texts_are_retained_with_retrieval_identity() -> None:
    for name, minimum in (("JPL-Image-Use", 450), ("NASA-Media-Use", 1000)):
        text = (ROOT / "LICENSES" / ("LicenseRef-" + name + ".txt")).read_text()
        assert len(text.split()) >= minimum
        assert "Read the full linked policy for all terms" not in text
    evidence = json.loads((ROOT / "data/image-policy-evidence.json").read_text())
    assert evidence["schema_version"] == 1
    assert len(evidence["policies"]) == 2
    for row in evidence["policies"]:
        assert re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}", row["retrieved"])
        assert re.fullmatch(r"[0-9a-f]{64}", row["page_sha256"])
        assert row["representation"] in {"HTML", "rendered-page-text"}
        assert urlparse(row["url"]).hostname in {"www.jpl.nasa.gov", "www.nasa.gov"}
        assert (
            hashlib.sha256((ROOT / row["license_path"]).read_bytes()).hexdigest()
            == row["policy_text_sha256"]
        )


def test_each_jpl_or_nasa_texture_has_product_specific_ownership_evidence() -> None:
    evidence = json.loads((ROOT / "data/image-policy-evidence.json").read_text())
    recipe = json.loads((ROOT / "data/images/planets.json").read_text())
    wanted = {
        row["path"]: row
        for row in recipe["textures"]
        if row["license"]
        in {
            "LicenseRef-JPL-Image-Use",
            "LicenseRef-NASA-Media-Use",
            "LicenseRef-NASA-Public-Domain",
        }
    }
    rows = {row["path"]: row for row in evidence["products"]}
    assert len(rows) == len(evidence["products"]) == 26
    assert rows.keys() == wanted.keys()
    for name, row in rows.items():
        assert row["source_sha256"] == wanted[name]["source"]["sha256"]
        assert row["credit"] == wanted[name]["credit"]
        assert row["creator"] and row["owner_evidence"]
        assert re.fullmatch(r"[0-9a-f]{64}", row["page_sha256"])
        assert urlparse(row["product_page"]).hostname in {
            "maps.jpl.nasa.gov",
            "science.nasa.gov",
            "svs.gsfc.nasa.gov",
            "images-api.nasa.gov",
        }
        if wanted[name]["license"] == "LicenseRef-JPL-Image-Use":
            assert row["owner"] in {"Caltech/JPL/USGS", "JPL/Caltech", "JPL/Caltech (McAuley)"}
            assert row["source_file"] in wanted[name]["source"]["url"]
            assert "Courtesy NASA/JPL-Caltech" in row["credit"]
    assert "Mariner 10" in rows["tools/data/planet/mercury.jpg"]["credit"]
    assert "McAuley" in rows["tools/data/planet/venus.jpg"]["credit"]
    assert "fictitious" in rows["tools/data/planet/titan.jpg"]["credit"]
