# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import hashlib
import json
import shutil
from pathlib import Path
from typing import Any

import pytest

from tools.compliance.interpretations import AUTHORIZED, load_interpretations, notice_digest
from tools.compliance.scan_policy import check, compatible

ROOT = Path(__file__).resolve().parents[2]


def fixture(root: Path) -> tuple[dict[str, Any], set[str]]:
    manifest = json.loads((ROOT / "docs/provenance/indi-or-later.json").read_text())
    paths = {row["path"] for row in manifest["records"]}
    paths |= {"docs/provenance/indi-or-later.json"}
    for name in paths:
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, path)
    selected = {row["path"] for row in manifest["records"] if "choice" in row}
    records = {row["path"]: row for row in manifest["records"]}
    report = {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": [
            {
                "type": "file",
                "path": name,
                "sha256": hashlib.sha256((root / name).read_bytes()).hexdigest(),
                "scan_errors": [],
                "detected_license_expression_spdx": records[name]["scan_expression"],
            }
            for name in sorted(selected)
        ],
    }
    return report, selected


def test_accepted_owner_interpretation_pins_notices_not_ordinary_caller_code(
    tmp_path: Path,
) -> None:
    report, selected = fixture(tmp_path)
    path = tmp_path / "skychart/fu_config_system.pas"
    before = notice_digest(path.read_bytes())
    path.write_bytes(path.read_bytes() + b"\n// ordinary caller integration change\n")
    assert notice_digest(path.read_bytes()) == before
    for row in report["files"]:
        row["sha256"] = hashlib.sha256((tmp_path / row["path"]).read_bytes()).hexdigest()
    accepted = load_interpretations(tmp_path)
    allowed = json.loads((ROOT / "config/scancode-known-exceptions.json").read_text())["files"]
    allowed = {key: value for key, value in allowed.items() if key in selected}
    result = check(tmp_path, report, allowed, expected=selected, interpretations=accepted)
    assert result["result"] == "pass", result
    assert {row["path"] for row in result["interpretations"]} == selected
    assert result["exceptions"] == []
    assert not compatible("GPL-2.0-only")


@pytest.mark.parametrize(
    "change", ["notice", "grant", "authorization", "extra_path", "duplicate_notice"]
)
def test_missing_or_changed_interpretation_evidence_fails_closed(
    tmp_path: Path, change: str
) -> None:
    fixture(tmp_path)
    if change in {"notice", "duplicate_notice"}:
        path = tmp_path / "skychart/fu_config_system.pas"
        content = path.read_bytes()
        path.write_bytes(
            content.replace(b"either version 2", b"only version 2")
            if change == "notice"
            else content + content
        )
    elif change == "grant":
        path = tmp_path / "system_integration/MacOSX/readme.txt"
        path.write_bytes(path.read_bytes() + b"changed")
    else:
        path = tmp_path / "docs/provenance/indi-or-later.json"
        document = json.loads(path.read_text())
        if change == "authorization":
            document["owner_decision"] = "unapproved"
        else:
            document["records"].append({**document["records"][0], "path": "skychart/foreign.pas"})
        path.write_text(json.dumps(document))
    with pytest.raises(ValueError):
        load_interpretations(tmp_path)


def test_changed_scanner_expression_is_not_covered_by_the_owner_interpretation(
    tmp_path: Path,
) -> None:
    report, selected = fixture(tmp_path)
    report["files"][0]["detected_license_expression_spdx"] = "GPL-2.0-only AND LicenseRef-Unknown"
    result = check(
        tmp_path, report, {}, expected=selected, interpretations=load_interpretations(tmp_path)
    )
    assert result["result"] == "fail"
    assert result["errors"]


def test_notice_is_rechecked_at_scan_boundary(tmp_path: Path) -> None:
    report, selected = fixture(tmp_path)
    accepted = load_interpretations(tmp_path)
    path = tmp_path / report["files"][0]["path"]
    path.write_bytes(path.read_bytes().replace(b"either version 2", b"only version 2"))
    report["files"][0]["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
    result = check(tmp_path, report, {}, expected=selected, interpretations=accepted)
    assert result["result"] == "fail" and result["errors"]


def test_identical_notice_in_unrelated_file_is_not_owner_authorized(tmp_path: Path) -> None:
    report, selected = fixture(tmp_path)
    original = report["files"][0]
    path = "skychart/foreign.pas"
    shutil.copyfile(tmp_path / original["path"], tmp_path / path)
    report["files"].append({**original, "path": path})
    result = check(
        tmp_path,
        report,
        {},
        expected=selected | {path},
        interpretations=load_interpretations(tmp_path),
    )
    assert any(path in error for error in result["errors"])
    assert all(item["path"] != path for item in result["interpretations"])


GUI = "skychart/component/indiclient/pu_indigui.pas"


def test_gui_evidence_pins_its_notice_not_ordinary_upstream_code(tmp_path: Path) -> None:
    """Upstream 4.3-5059 edits pu_indigui.pas code while keeping its GPL-3 notice."""
    fixture(tmp_path)
    path = tmp_path / GUI
    content = path.read_bytes()
    path.write_bytes(content.replace(b"FonDestroy", b"FonGuiDestroy") + b"\n// caller change\n")
    assert path.read_bytes() != content
    assert set(load_interpretations(tmp_path)) == AUTHORIZED


@pytest.mark.parametrize(
    "change",
    [
        (b"either version 3 of the License, or", b"version 3 of the License only, or"),
        (b"(at your option) any later version.", b"."),
        (b"Copyright (C) 2015 Patrick Chevalley", b"Copyright (C) 2015 Someone Else"),
        (
            b"{\nCopyright (C) 2015",
            b"{\nCopyright (C) 2015}\n{\nThis program is free software:"
            b" GNU General Public License}\n{\nCopyright (C) 2015",
        ),
    ],
    ids=["version", "later_option", "author", "duplicate_notice"],
)
def test_changed_gui_notice_fails_closed(tmp_path: Path, change: tuple[bytes, bytes]) -> None:
    fixture(tmp_path)
    path = tmp_path / GUI
    content = path.read_bytes()
    assert change[0] in content
    path.write_bytes(content.replace(change[0], change[1], 1))
    with pytest.raises(ValueError):
        load_interpretations(tmp_path)


def test_gui_notice_pin_is_required(tmp_path: Path) -> None:
    fixture(tmp_path)
    path = tmp_path / "docs/provenance/indi-or-later.json"
    document = json.loads(path.read_text())
    for row in document["records"]:
        if row["path"] == GUI:
            row.pop("notice_sha256", None)
    path.write_text(json.dumps(document))
    with pytest.raises(ValueError):
        load_interpretations(tmp_path)


def test_other_supporting_evidence_keeps_full_file_identity(tmp_path: Path) -> None:
    fixture(tmp_path)
    for name in ("skychart/gpl.txt", "system_integration/MacOSX/readme.txt"):
        path = tmp_path / name
        original = path.read_bytes()
        path.write_bytes(original + b"\n")
        with pytest.raises(ValueError, match="program-wide O4 evidence changed"):
            load_interpretations(tmp_path)
        path.write_bytes(original)
