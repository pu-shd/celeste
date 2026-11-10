from __future__ import annotations

from pathlib import Path

import pytest

from cartes.boundary import Check
from cartes.errors import IntegrityError
from cartes.profile_native import validate_driver


@pytest.mark.parametrize("kind", ["missing", "symlink", "text", "intel", "nonexecutable", "empty"])
def test_profile_import_driver_missing_or_invalid_fails_closed(tmp_path: Path, kind: str) -> None:
    path = tmp_path / "profile-driver"
    if kind != "missing":
        data = b"\xcf\xfa\xed\xfe\x0c\x00\x00\x01" + bytes(32)
        if kind == "text":
            data = b"unexpected program"
        elif kind == "intel":
            data = b"\xcf\xfa\xed\xfe\x07\x00\x00\x01" + bytes(32)
        elif kind == "empty":
            data = b""
        path.write_bytes(data)
        path.chmod(0o644 if kind == "nonexecutable" else 0o555)
        if kind == "symlink":
            stored = path.with_name("stored")
            path.rename(stored)
            path.symlink_to(stored)
    with pytest.raises(IntegrityError):
        validate_driver(path)


def test_native_profile_driver_is_an_executable_arm64_artifact(tmp_path: Path) -> None:
    path = tmp_path / "profile-driver"
    path.write_bytes(b"\xcf\xfa\xed\xfe\x0c\x00\x00\x01" + bytes(32))
    path.chmod(0o555)
    assert validate_driver(path) == path


def test_guest_snapshot_script_records_real_file_bytes_kinds_and_modes(tmp_path: Path) -> None:
    import hashlib
    import sys

    from cartes.profile_native import SNAPSHOT_SCRIPT, parse_snapshot
    from cartes.runner import SubprocessRunner

    root = tmp_path / "upstream"
    (root / "database").mkdir(parents=True)
    file = root / "database/cdc.db"
    file.write_bytes(b"synthetic database bytes")
    file.chmod(0o600)
    result = SubprocessRunner().run([sys.executable, "-c", SNAPSHOT_SCRIPT, str(root)])
    snapshot = parse_snapshot(result.stdout)
    row = next(entry for entry in snapshot["entries"] if entry["path"] == "database/cdc.db")
    assert row == {
        "path": "database/cdc.db",
        "kind": "file",
        "mode": 0o600,
        "size": len(file.read_bytes()),
        "sha256": hashlib.sha256(file.read_bytes()).hexdigest(),
    }
    file.write_bytes(b"changed bytes")
    changed = SubprocessRunner().run([sys.executable, "-c", SNAPSHOT_SCRIPT, str(root)])
    assert parse_snapshot(changed.stdout) != snapshot


def test_guest_snapshot_rejects_symlinks_before_reading_outside_the_fixture(tmp_path: Path) -> None:
    import sys

    from cartes.profile_native import SNAPSHOT_SCRIPT
    from cartes.runner import SubprocessRunner

    root = tmp_path / "upstream"
    root.mkdir()
    outside = tmp_path / "outside"
    outside.write_bytes(b"outside")
    (root / "linked").symlink_to(outside)
    result = SubprocessRunner().run([sys.executable, "-c", SNAPSHOT_SCRIPT, str(root)], check=False)
    assert result.returncode != 0 and "linked or special" in result.stderr


@pytest.mark.parametrize("decision", ["imported", "declined"])
def test_guest_decision_validation_checks_real_files_and_marker(
    tmp_path: Path, decision: str
) -> None:
    import hashlib
    import json
    import sys

    from cartes.profile_native import DECISION_SCRIPT
    from cartes.runner import SubprocessRunner

    root = tmp_path / "product"
    root.mkdir()
    (root / "profile-import.ini").write_text(
        "[profile-import]\nschema-version=1\ndecision=" + decision + "\n"
    )
    digest = "a" * 64
    if decision == "imported":
        (root / "database").mkdir()
        (root / "database/cdc.db").write_bytes(b"synthetic database bytes")
        digest = hashlib.sha256((root / "database/cdc.db").read_bytes()).hexdigest()
        (root / "catalog").mkdir()
        (root / "catalog/owner-import-fixture.txt").write_text("profile-import-fixture-v1\n")
    result = SubprocessRunner().run(
        [sys.executable, "-c", DECISION_SCRIPT, str(root), decision, digest]
    )
    assert json.loads(result.stdout) == {
        "schema_version": 1,
        "result": "pass",
        "decision": decision,
    }
    if decision == "imported":
        (root / "database/cdc.db").write_bytes(b"wrong bytes")
    else:
        (root / "unexpected-data").write_bytes(b"wrongly imported")
    failed = SubprocessRunner().run(
        [sys.executable, "-c", DECISION_SCRIPT, str(root), decision, digest], check=False
    )
    assert failed.returncode != 0


@pytest.mark.parametrize(
    "mutation",
    [
        "boolean_schema",
        "missing_result",
        "empty",
        "traversal",
        "duplicate",
        "unknown_kind",
        "missing_hash",
        "boolean_mode",
    ],
)
def test_native_snapshot_parser_rejects_unparsed_or_unsafe_evidence(mutation: str) -> None:
    import json

    from cartes.profile_native import parse_snapshot

    root = {"path": ".", "kind": "directory", "mode": 0o700, "size": 0, "sha256": None}
    file = {"path": "database/cdc.db", "kind": "file", "mode": 0o600, "size": 5, "sha256": "a" * 64}
    document = {"schema_version": 1, "result": "pass", "entries": [root, file]}
    if mutation == "boolean_schema":
        document["schema_version"] = True
    elif mutation == "missing_result":
        document.pop("result")
    elif mutation == "empty":
        document["entries"] = []
    elif mutation == "traversal":
        file["path"] = "../outside"
    elif mutation == "duplicate":
        document["entries"] = [root, file, dict(file)]
    elif mutation == "unknown_kind":
        file["kind"] = "symlink"
    elif mutation == "missing_hash":
        file["sha256"] = None
    else:
        file["mode"] = True
    with pytest.raises(IntegrityError):
        parse_snapshot(json.dumps(document))


def profile_check(
    tmp_path: Path, overrides: dict[str, tuple[int, str, str]] | None = None
) -> tuple[Check, list[list[str]]]:
    from cartes import branding, profile_native
    from tests.branding_fixtures import upstream_distribution, write_source
    from tests.profile_fixtures import write_driver
    from tests.test_vm import World, _candidate, _golden, _host

    identity = branding.load(write_source(tmp_path / "source"))
    candidate = upstream_distribution(tmp_path / "product")
    branding.apply_to_distribution(candidate, identity)
    baseline = _candidate(tmp_path / "baseline")
    driver = write_driver(tmp_path / "profile-driver")
    world = World(tmp_path, vms={"cartes-golden-0123456789abcdef": {}}, overrides=overrides or {})
    host, *_ = _host(world, tmp_path)
    result = profile_native.check(
        host, _golden(), "4.3-5054-c1", candidate, baseline, driver, identity
    )
    assert not any(name.startswith("cartes-build-") for name in world.vms)
    return result, world.remote


def test_native_profile_check_exercises_explicit_decline_then_accept_in_the_guest(
    tmp_path: Path,
) -> None:
    from cartes.vm import GUEST_HOME

    result, commands = profile_check(tmp_path)
    assert result.name == "launch.with_existing_upstream_profile" and result.result == "pass"
    calls = [command for command in commands if Path(command[0]).name == "profile-driver"]
    previous = str(GUEST_HOME / "Library/Application Support/skychart")
    target = str(GUEST_HOME / "Library/Application Support/Example Observatory")
    assert [command[1:] for command in calls] == [
        [previous, target, "decline"],
        [previous, target, "accept"],
    ]
    deletes = [command for command in commands if command[:3] == ["/bin/rm", "-rf", "--"]]
    assert deletes == [["/bin/rm", "-rf", "--", target]]
    assert "original profile unchanged" in result.detail and "without INI" in result.detail


def test_native_profile_check_rejects_silent_or_wrong_acceptance_output(tmp_path: Path) -> None:
    from cartes.vm import GUEST_HOME, GUEST_TEST

    previous = GUEST_HOME / "Library/Application Support/skychart"
    target = previous.with_name("Example Observatory")
    command = f"{GUEST_TEST}/profile-driver {previous} {target} accept"
    result, _ = profile_check(tmp_path, {command: (0, "PROFILE_IMPORT result=declined\n", "")})
    assert result.result == "fail" and "accept" in result.detail


def test_native_profile_check_rejects_changes_to_the_original_profile(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    from cartes import profile_native

    before = {"entries": [{"path": "database/cdc.db", "sha256": "a" * 64}]}
    after = {"entries": [{"path": "database/cdc.db", "sha256": "b" * 64}]}
    snapshots = iter([before, after])
    monkeypatch.setattr(profile_native, "_snapshot", lambda *args: next(snapshots))
    result, _ = profile_check(tmp_path)
    assert result.result == "fail" and "original upstream profile changed" in result.detail


@pytest.mark.parametrize("failure", ["baseline_exit", "missing_trace", "unparsed_snapshot"])
def test_native_profile_check_retains_baseline_trace_and_evidence_gates(
    tmp_path: Path, failure: str
) -> None:
    if failure == "baseline_exit":
        overrides = {"/usr/bin/open -n": (1, "exited\n", "")}
    elif failure == "missing_trace":
        overrides = {"/cdc_trace.txt": (0, "unparsed trace", "")}
    else:
        overrides = {"profile-snapshot-v1": (0, "", "")}
    if failure == "unparsed_snapshot":
        with pytest.raises(IntegrityError, match="unparsed native profile snapshot"):
            profile_check(tmp_path, overrides)
    else:
        result, _ = profile_check(tmp_path, overrides)
        assert result.result == "fail"


def test_native_decision_parser_rejects_boolean_schema_version() -> None:
    import json
    from typing import cast
    from unittest.mock import Mock

    from cartes import profile_native
    from cartes.vm import Guest
    from tests.fakes import FakeRunner

    mock_guest = Mock(spec=Guest)
    mock_guest.command.side_effect = lambda args: args
    runner = FakeRunner().on(
        "/bin/bash",
        out=json.dumps({"schema_version": True, "result": "pass", "decision": "imported"}),
    )
    with pytest.raises(IntegrityError, match="native import decision"):
        profile_native._decision(
            runner, cast(Guest, mock_guest), Path("/guest"), "imported", "a" * 64
        )


def test_clean_profile_import_gate_requires_no_guest_python_runtime(tmp_path: Path) -> None:
    result, commands = profile_check(
        tmp_path, {"/usr/bin/python3": (127, "", "Python is absent on the clean image")}
    )
    assert result.result == "pass"
    assert not any("python" in Path(command[0]).name for command in commands)
