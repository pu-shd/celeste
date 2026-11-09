from __future__ import annotations

import json
from pathlib import Path

import pytest

from cartes import legalassets
from cartes.errors import IntegrityError


def fixture(tmp_path: Path) -> Path:
    sources = tmp_path / "sources"
    for component, names in legalassets.REQUIRED.items():
        base = sources / component
        for name in names:
            target = base / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text("Original full legal fixture: " + name + "\n")
    sky = sources / "skychart"
    for name in legalassets.REQUIRED_LICENSES:
        target = sky / "LICENSES" / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text("Full retained license: " + name + "\n")
    native = sky / "native-sources"
    for component, names in legalassets.NATIVE.items():
        for name in names:
            target = native / component / "one-pinned-source" / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text("Native original notice: " + component + "/" + name + "\n")
    recipes = sky / "data/images/planets.json"
    recipes.parent.mkdir(parents=True, exist_ok=True)
    credits = json.loads(
        (Path(__file__).resolve().parents[1] / "config/required-texture-credits.json").read_text()
    )["credits"]
    recipes.write_text(
        json.dumps(
            {"textures": [{"path": name, "credit": credit} for name, credit in credits.items()]}
        )
    )
    notices = sky / "NOTICES.txt"
    notices.write_text("\n".join(legalassets.REQUIRED_CREDITS) + "\n")
    (sky / "data/PROVENANCE.json").write_text(json.dumps({"schema_version": 1, "files": []}))
    (sky / "LICENSES/LicenseRef-NAIF-Kernels.txt").write_text("Full original NAIF fixture terms.")
    return sources


def test_legal_assets_preserve_every_text_and_all_34_exact_texture_credits(tmp_path: Path) -> None:
    sources = fixture(tmp_path)
    payload = legalassets.collect(sources)
    assert (
        payload["LICENSES/skychart/GPL-3.0-or-later.txt"]
        == (sources / "skychart/LICENSES/GPL-3.0-or-later.txt").read_bytes()
    )
    notices = payload["NOTICES.txt"].decode()
    credits = json.loads((sources / "skychart/data/images/planets.json").read_text())["textures"]
    assert len(credits) == 34
    for row in credits:
        assert row["credit"] in notices
    for component, names in legalassets.NATIVE.items():
        for name in names:
            assert (
                payload[f"LICENSES/{component}/{name}"]
                == (
                    sources / "skychart/native-sources" / component / "one-pinned-source" / name
                ).read_bytes()
            )
    candidate = tmp_path / "candidate"
    candidate.mkdir()
    summary = legalassets.install(sources, candidate)
    assert summary["result"] == "pass"
    assert summary["license_files"] >= 20
    legalassets.check(sources, candidate)
    (candidate / "NOTICES.txt").write_text(notices.replace(credits[0]["credit"], ""))
    with pytest.raises(IntegrityError, match="legal asset"):
        legalassets.check(sources, candidate)


@pytest.mark.parametrize(
    "missing",
    [
        "skychart/LICENSES/GPL-3.0-or-later.txt",
        "skychart/NOTICES.txt",
        "fpc/rtl/COPYING.FPC",
        "lazarus/components/PascalScript/LICENSE.md",
        "skychart/native-sources/jpeg/one-pinned-source/README",
    ],
)
def test_missing_legal_inputs_fail_closed(tmp_path: Path, missing: str) -> None:
    sources = fixture(tmp_path)
    (sources / missing).unlink()
    with pytest.raises(IntegrityError):
        legalassets.collect(sources)


def test_changed_reviewed_credit_and_empty_license_fail_closed(tmp_path: Path) -> None:
    sources = fixture(tmp_path)
    recipe = sources / "skychart/data/images/planets.json"
    document = json.loads(recipe.read_text())
    document["textures"][0]["credit"] = "NASA generic substitute"
    recipe.write_text(json.dumps(document))
    with pytest.raises(IntegrityError, match="invalid texture credits"):
        legalassets.collect(sources)
    sources = fixture(tmp_path)
    (sources / "skychart/LICENSES/GPL-3.0-or-later.txt").write_bytes(b"")
    with pytest.raises(IntegrityError, match="empty legal input"):
        legalassets.collect(sources)


def test_release_legal_archive_and_full_notices_retain_every_original_text(tmp_path: Path) -> None:
    import tarfile

    sources = fixture(tmp_path)
    payload = legalassets.collect(sources)
    notices = legalassets.full_notices(payload)
    for name, content in payload.items():
        if name.startswith("LICENSES/") and not name.endswith(".json"):
            assert content.decode() in notices
    first = legalassets.write_archive(payload, tmp_path / "licenses.tar.gz")
    second = legalassets.write_archive(payload, tmp_path / "repeat.tar.gz")
    assert first.read_bytes() == second.read_bytes()
    with tarfile.open(first) as archive:
        assert len(archive.getnames()) == len(payload)
        for name, content in payload.items():
            member = archive.extractfile(name)
            assert member is not None and member.read() == content


def test_final_asset_copy_retains_prepared_legal_assets(tmp_path: Path) -> None:
    from cartes import package

    prepared = tmp_path / "prepared"
    prepared.mkdir()
    inputs = {}
    for key, name in (
        ("source_notices", "LICENSE-NOTICES.txt"),
        ("source_archive", "source.tar.gz"),
        ("legal_archive", "legal.tar.gz"),
    ):
        path = prepared / name
        path.write_bytes(("Exact prepared bytes: " + key).encode())
        inputs[key] = path
    result = package.copy_prepared_legal_assets(inputs, tmp_path / "dist")
    assert set(result) == {"notices", "source", "legal_archive"}
    for output, input_key in (
        ("notices", "source_notices"),
        ("source", "source_archive"),
        ("legal_archive", "legal_archive"),
    ):
        assert result[output].read_bytes() == inputs[input_key].read_bytes()
    (inputs["legal_archive"]).unlink()
    with pytest.raises(IntegrityError, match="prepared legal asset"):
        package.copy_prepared_legal_assets(inputs, tmp_path / "missing")


def test_actual_bgrabitmap_grant_and_original_bsd_credit_are_mandatory(tmp_path: Path) -> None:
    sources = fixture(tmp_path)
    grant = sources / "skychart/LICENSES/LicenseRef-BGRABitmap-11.6.6-Modified-LGPL-3.0.txt"
    grant.write_text("Original author grant fixture")
    grant.unlink()
    with pytest.raises(IntegrityError, match="required full license texts"):
        legalassets.collect(sources)
    sources = fixture(tmp_path)
    notices = sources / "skychart/NOTICES.txt"
    notices.write_text(
        notices.read_text().replace("Copyright 2019 Joe Drago. All rights reserved.", "")
    )
    with pytest.raises(IntegrityError, match="required credit"):
        legalassets.collect(sources)
