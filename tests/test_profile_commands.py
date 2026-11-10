from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

import pytest

from cartes.errors import IntegrityError
from cartes.profile_commands import DECISION_COMMAND, SNAPSHOT_COMMAND, parse_snapshot_transport
from cartes.runner import SubprocessRunner


def snapshot_command() -> str:
    # Only test utility syntax differs in the Linux Docker suite. Production uses
    # the unmodified macOS command; the full clean-VM gate tests it natively.
    if sys.platform == "darwin":
        return SNAPSHOT_COMMAND
    return (
        SNAPSHOT_COMMAND.replace("/usr/bin/find -s", "/usr/bin/find")
        .replace("/usr/bin/stat -f %Lp", "/usr/bin/stat -c %a")
        .replace("/usr/bin/stat -f %z", "/usr/bin/stat -c %s")
    )


def test_clean_macos_snapshot_matches_the_reference_bytes_kinds_and_modes(tmp_path: Path) -> None:
    from cartes.profile_native import SNAPSHOT_SCRIPT, parse_snapshot

    root = tmp_path / "old profile"
    (root / "catalog with spaces").mkdir(parents=True)
    file = root / "catalog with spaces/own file.txt"
    file.write_bytes(b"owned binary\0fixture\n")
    file.chmod(0o600)
    runner = SubprocessRunner()
    actual = runner.run(["/bin/bash", "-c", snapshot_command(), "sh", str(root)])
    reference = runner.run([sys.executable, "-c", SNAPSHOT_SCRIPT, str(root)])
    assert parse_snapshot_transport(actual.stdout) == parse_snapshot(reference.stdout)
    file.write_bytes(b"changed")
    changed = runner.run(["/bin/bash", "-c", snapshot_command(), "sh", str(root)])
    assert parse_snapshot_transport(changed.stdout) != parse_snapshot_transport(actual.stdout)


def test_clean_snapshot_rejects_links_instead_of_reading_their_target(tmp_path: Path) -> None:
    root = tmp_path / "root"
    root.mkdir()
    (root / "link").symlink_to(tmp_path)
    actual = SubprocessRunner().run(
        ["/bin/bash", "-c", snapshot_command(), "sh", str(root)], check=False
    )
    assert actual.returncode != 0
    with pytest.raises(IntegrityError):
        parse_snapshot_transport(actual.stdout)


@pytest.mark.parametrize(
    "text",
    [
        "",
        "PROFILE_SNAPSHOT_V1\0END\0",
        "PROFILE_SNAPSHOT_V1\0.\0directory\0700\00\0-\0",
        "PROFILE_SNAPSHOT_V1\0.\0directory\0999\00\0-\0END\0",
        "PROFILE_SNAPSHOT_V1\0..\0directory\0700\00\0-\0END\0",
    ],
)
def test_snapshot_transport_rejects_missing_or_unparsed_evidence(text: str) -> None:
    with pytest.raises(IntegrityError):
        parse_snapshot_transport(text)


@pytest.mark.parametrize("decision", ["imported", "declined"])
def test_clean_macos_decision_checks_real_files_and_requires_exact_bytes(
    tmp_path: Path, decision: str
) -> None:
    root = tmp_path / "new profile"
    root.mkdir()
    (root / "profile-import.ini").write_text(
        "[profile-import]\nschema-version=1\ndecision=" + decision + "\n"
    )
    digest = "a" * 64
    if decision == "imported":
        (root / "database").mkdir()
        (root / "database/cdc.db").write_bytes(b"owned database bytes")
        digest = hashlib.sha256((root / "database/cdc.db").read_bytes()).hexdigest()
        (root / "catalog").mkdir()
        (root / "catalog/owner-import-fixture.txt").write_text("profile-import-fixture-v1\n")
    runner = SubprocessRunner()
    command = ["/bin/bash", "-c", DECISION_COMMAND, "sh", str(root), decision, digest]
    result = runner.run(command)
    assert json.loads(result.stdout) == {
        "schema_version": 1,
        "result": "pass",
        "decision": decision,
    }
    if decision == "imported":
        (root / "catalog/owner-import-fixture.txt").write_text("profile-import-fixture-v1")
    else:
        (root / "unexpected").write_bytes(b"wrongly imported")
    assert runner.run(command, check=False).returncode != 0
