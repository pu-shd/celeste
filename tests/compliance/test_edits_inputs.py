# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import json
import re
from collections import Counter
from pathlib import Path

from tools.testing.edits_inputs import generate

ROOT = Path(__file__).resolve().parents[2]


def test_public_probe_manifest_is_complete_reproducible_and_nonempty() -> None:
    expected = {
        "construct": 6,
        "parse": 88,
        "writes": 26,
        "range": 36,
        "retained": 64,
        "limits": 28,
        "ordering": 12,
        "events": 4,
        "state": 12,
        "views": 4,
        "format": 36,
        "forms": 140,
        "resources": 374,
        "mouse-construction": 2,
        "mouse-wheel": 24,
        "mouse-state": 12,
        "used-range": 735,
        "mouse-range": 80,
        "mouse-permission": 12,
    }
    data = json.loads((ROOT / "tests/edits/inputs.json").read_text())
    assert data["planned"] == len(data["cases"]) == sum(expected.values()) == 1695
    assert Counter(case["id"].split("/")[1] for case in data["cases"]) == expected
    assert len({case["id"] for case in data["cases"]}) == 1695
    assert all(
        case["fixtures"] and all(item["steps"] for item in case["fixtures"])
        for case in data["cases"]
    )
    generated, ui, units, registry = generate()
    assert generated == data
    assert ui == json.loads((ROOT / "tests/edits/ui-manifest.json").read_text())
    assert units in (ROOT / "tests/edits/ui-units.inc").read_text()
    assert registry in (ROOT / "tests/edits/ui-registry.inc").read_text()


def test_every_application_form_frame_and_original_control_is_in_scope() -> None:
    data = json.loads((ROOT / "tests/edits/inputs.json").read_text())
    ui = json.loads((ROOT / "tests/edits/ui-manifest.json").read_text())
    actual_paths = {
        p.relative_to(ROOT).as_posix()
        for directory in ("skychart", "varobs")
        for p in (ROOT / directory).glob("*.lfm")
    }
    assert {item["path"] for item in ui["forms"]} == actual_paths
    assert len(actual_paths) == 71
    assert Counter(item["ancestor"] for item in ui["forms"]) == {"TForm": 58, "TFrame": 13}
    assert Counter(item["kind"] for item in data["controls"]) == {
        "TFloatEdit": 83,
        "TLongEdit": 64,
        "TMouseUpDown": 40,
    }


def test_recording_requires_originals_and_comparison_requires_frozen_evidence() -> None:
    script = (ROOT / "scripts/edit-vectors.sh").read_text()
    assert "kern.hv_vmm_present" in script and "CELESTE_COMPILE_CONTAINER" in script
    assert "replacement cannot record original vectors" in script
    assert '"$test_root/repeated-$target.json" "$report" --compare' in script
    source = (ROOT / "tests/edits/vectors.pas").read_text()
    assert "unchanged original implementation source" in source
    assert "frozen platform oracle is mandatory" in source
    assert "only original-recording oracle accepted" in source
    assert "frozen original case mismatch" in source


def test_original_observations_are_exported_after_repeat_validation() -> None:
    script = (ROOT / "scripts/edit-vectors.sh").read_text()
    assert "CATOASTRO_EDITS_ORACLE_BEGIN" in script
    assert "CATOASTRO_EDITS_ORACLE_END" in script
    assert script.index("repeated-$target.json") < script.index("CATOASTRO_EDITS_ORACLE_BEGIN")


def test_original_linux_probe_has_bounded_execution_and_visible_ui_progress() -> None:
    script = (ROOT / "scripts/edit-vectors.sh").read_text()
    assert "timeout --kill-after=10s 180s xvfb-run" in script
    source = (ROOT / "tests/edits/vectors.pas").read_text()
    assert "CATOASTRO_EDIT_UI_BEGIN " in source
    assert "CATOASTRO_EDIT_UI_READY " in source


def test_asynchronous_gui_errors_fail_visibly_with_current_case() -> None:
    source = (ROOT / "tests/edits/vectors.pas").read_text()
    assert "Application.OnException:=@Recorder.ApplicationFailure" in source
    assert "CATOASTRO_EDIT_CASE_BEGIN " in source
    assert "CATOASTRO_EDIT_FIXTURE " in source


def test_existing_frozen_platform_oracle_is_checked_even_during_recording() -> None:
    script = (ROOT / "scripts/edit-vectors.sh").read_text()
    assert 'run_probe "$test_root/frozen-$target.json" "$oracle" --compare' in script


def test_progress_flush_qualifies_standard_output_despite_json_result_name() -> None:
    source = (ROOT / "tests/edits/vectors.pas").read_text()
    assert "Flush(Output)" not in source
    assert "Flush(System.Output)" in source


def test_report_completeness_is_checked_outside_gui_process_exit_status() -> None:
    script = (ROOT / "scripts/edit-vectors.sh").read_text()
    assert "tests/edits/check_report.pas" in script
    assert '"$binary_root/check_report"' in script
    assert "CATOASTRO_EDIT_MAP_BEGIN" in script
    assert "report checker rejects incomplete counts" in script
    assert '[ "$probe_status" -ne 0 ]' in script


def test_normal_builds_compare_both_frozen_original_platform_oracles() -> None:
    import hashlib

    expected = {
        "aarch64-darwin": "a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c",
        "aarch64-linux": "d8f43e28debe30ca6eba44fcbe11dba04b4a369e660dbc72f0835bd8f5b10de2",
    }
    inputs = json.loads((ROOT / "tests/edits/inputs.json").read_text())
    for platform, digest in expected.items():
        path = ROOT / f"tests/edits/original-{platform}.json"
        assert hashlib.sha256(path.read_bytes()).hexdigest() == digest
        oracle = json.loads(path.read_text())
        assert oracle["original_recording"] is True
        assert oracle["planned"] == oracle["completed"] == len(inputs["cases"])
        assert oracle["failures"] == 0 and oracle["result"] == "pass"
        assert [case["id"] for case in oracle["cases"]] == [case["id"] for case in inputs["cases"]]
    for relative in ("skychart/Makefile.in", "scripts/compile.sh"):
        text = (ROOT / relative).read_text()
        assert "edit-vectors.sh --compare" in text
        assert "edit-vectors.sh --record-original" not in text


def test_roots_added_after_h1_load_without_changing_frozen_inputs() -> None:
    """Upstream 4.3-5070 added the fu_obslist frame. The recorded oracles pin
    the inputs' hash, so a new root adding probe cases would fail every
    comparison; it loads through the UI manifest instead."""
    from tools.testing.edits_inputs import POST_H1_ROOTS

    data = json.loads((ROOT / "tests/edits/inputs.json").read_text())
    ui = json.loads((ROOT / "tests/edits/ui-manifest.json").read_text())
    roots = {item["path"] for item in ui["forms"]}
    probed = {
        fixture["resource"]
        for case in data["cases"]
        for fixture in case["fixtures"]
        if fixture.get("kind") == "resource-root"
    }
    assert POST_H1_ROOTS <= roots
    assert not POST_H1_ROOTS & probed
    assert probed | POST_H1_ROOTS == roots


def test_probe_form_count_matches_the_ui_manifest() -> None:
    """The Linux edits probe requires an exact form count; a merge that adds
    a form to the UI manifest (4.3-5070's fu_obslist frame) failed CI with
    "complete static form/control inventory" until the probe was updated."""
    source = (ROOT / "tests/edits/vectors.pas").read_text()
    manifest = json.loads((ROOT / "tests/edits/ui-manifest.json").read_text())
    count = re.search(r"UIManifest\.Arrays\['forms'\]\.Count=(\d+)", source)
    assert count is not None
    assert int(count.group(1)) == len(manifest["forms"])
    # The probe links a class per form; it checked 70 after the inventory
    # check passed, failing "all UI classes linked".
    linked = re.search(r"Length\(Registry\)=(\d+)", source)
    assert linked is not None
    assert int(linked.group(1)) == len(manifest["forms"])
    registry = (ROOT / "tests/edits/ui-registry.inc").read_text()
    assert registry.count("RegisterUI(") == len(manifest["forms"])
