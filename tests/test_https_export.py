from __future__ import annotations

import json
from pathlib import Path

import pytest

from cartes.errors import IntegrityError
from cartes.https_native import case_specs, validate_export
from tests.https_fixtures import write_export


def test_all_exported_live_and_negative_cases_are_rechecked(tmp_path: Path) -> None:
    pins = write_export(tmp_path)
    checked = validate_export(tmp_path, pins)
    assert checked["result"] == "pass" and len(checked["cases"]) == 5
    (tmp_path / "all-500.json").unlink()
    with pytest.raises(IntegrityError):
        validate_export(tmp_path, pins)


@pytest.mark.parametrize(
    "change",
    ["missing_case", "wrong_status", "unsafe_path", "skipped", "non_object", "false_claim"],
)
def test_incomplete_or_inconsistent_exported_case_evidence_fails(
    tmp_path: Path, change: str
) -> None:
    pins = write_export(tmp_path)
    path = tmp_path / "cases.json"
    document = json.loads(path.read_text())
    if change == "missing_case":
        document["cases"].pop()
    elif change == "wrong_status":
        document["cases"][0]["states"] = ["verified", "verified"]
    elif change == "unsafe_path":
        document["cases"][0]["input"] = "../../outside.json"
    elif change == "non_object":
        document["cases"][0] = None
    elif change == "false_claim":
        document["cases"][0]["expected_pass"] = True
    else:
        document["cases"][0]["result"] = "skipped"
    path.write_text(json.dumps(document))
    with pytest.raises(IntegrityError):
        validate_export(tmp_path, pins)


@pytest.mark.parametrize("port", [0, -1, 65536, True])
def test_fixture_server_ports_are_validated_before_use(port: int) -> None:
    with pytest.raises(IntegrityError):
        case_specs({"good": port, "bad": 3, "wrong-host": 4})
