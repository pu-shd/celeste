# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

from tools.compliance import scan_policy
from tools.compliance.interpretations import load_interpretations

ROOT = Path(__file__).resolve().parents[2]


def test_original_artwork_uses_its_embedded_cc_by_4_grants() -> None:
    from tools.compliance import source_grants

    records = source_grants.load(ROOT, required=True)
    for path in (
        "skychart/bitmaps/catgenicon/catgen.svg",
        "varobs/bitmaps/mainicon/varobs.svg",
    ):
        content = (ROOT / path).read_bytes()
        assert b"Mattia Verga" in content
        assert b"http://creativecommons.org/licenses/by/4.0/" in content
        resolved = source_grants.resolve(records, path, content, "CC-BY-3.0")
        assert resolved is not None and resolved["effective_expression"] == "CC-BY-4.0"


def test_exact_source_grants_resolve_known_classifier_failures() -> None:
    document = json.loads((ROOT / "docs/provenance/source-license-elections.json").read_text())
    rows = []
    for record in document["records"]:
        rows.append(
            {
                "type": "file",
                "path": record["path"],
                "scan_errors": [],
                "sha256": hashlib.sha256((ROOT / record["path"]).read_bytes()).hexdigest(),
                "detected_license_expression_spdx": record["scan_expression"],
            }
        )
    report = {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": rows,
    }
    result = scan_policy.check(ROOT, report, {}, expected={row["path"] for row in rows})
    assert result["result"] == "pass"
    assert result["exceptions"] == []
    assert len(result["interpretations"]) == 44


def test_existing_o4_ntp_choice_is_compatible_with_the_reviewed_policy() -> None:
    assert scan_policy.compatible("NTP-0")
    name = "skychart/component/indiclient/indibasedevice.pas"
    content = (ROOT / name).read_bytes()
    record = load_interpretations(ROOT)[name]
    report = {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": [
            {
                "type": "file",
                "path": name,
                "scan_errors": [],
                "sha256": hashlib.sha256(content).hexdigest(),
                "detected_license_expression_spdx": record["scan_expression"],
            }
        ],
    }
    result = scan_policy.check(
        ROOT, report, {}, expected={name}, interpretations=load_interpretations(ROOT)
    )
    assert result["result"] == "pass"
    assert result["exceptions"] == []


def test_source_grants_reject_changed_bytes_scope_expression_and_policy() -> None:
    from tools.compliance import source_grants

    records = source_grants.load(ROOT, required=True)
    for name, record in records.items():
        original = (ROOT / name).read_bytes().removeprefix(source_grants.MODIFICATION_NOTICE)
        expression = record["scan_expression"]
        assert source_grants.resolve(records, name, original, expression)
        notice = source_grants.MODIFICATION_NOTICE
        assert source_grants.resolve(records, name, notice + original, expression)
        for changed in (
            original + b" ",
            b"// changed grant\n" + original,
            notice + notice + original,
            notice.replace(b"2026", b"2025") + original,
        ):
            assert source_grants.resolve(records, name, changed, expression) is None
        assert source_grants.resolve(records, name + ".other", original, expression) is None
        assert source_grants.resolve(records, name, original, "MIT") is None
        report = {
            "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
            "files": [
                {
                    "type": "file",
                    "path": name,
                    "scan_errors": [],
                    "sha256": hashlib.sha256(original).hexdigest(),
                    "detected_license_expression_spdx": expression,
                }
            ],
        }
        assert (
            scan_policy.check(ROOT, report, {}, expected={name}, approved=frozenset())["result"]
            == "fail"
        )


def test_source_grants_reject_changed_inventory_and_supporting_evidence(tmp_path: Path) -> None:
    import shutil

    import pytest

    from tools.compliance import source_grants

    manifest = ROOT / source_grants.MANIFEST
    document = json.loads(manifest.read_text())
    for name in [source_grants.MANIFEST, *document["evidence"]]:
        target = tmp_path / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, target)
    assert len(source_grants.load(tmp_path, required=True)) == 44
    target = tmp_path / source_grants.MANIFEST
    target.write_bytes(target.read_bytes() + b" ")
    with pytest.raises(ValueError, match="inventory changed"):
        source_grants.load(tmp_path, required=True)
    shutil.copyfile(manifest, target)
    for name in document["evidence"]:
        target = tmp_path / name
        target.write_bytes(target.read_bytes() + b" ")
        with pytest.raises(ValueError, match="supporting evidence changed"):
            source_grants.load(tmp_path, required=True)
        shutil.copyfile(ROOT / name, target)
    (tmp_path / source_grants.MANIFEST).unlink()
    with pytest.raises(ValueError, match="missing or unsafe"):
        source_grants.load(tmp_path, required=True)
