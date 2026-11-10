"""Native import evidence in a disposable guest; application code never runs here."""

from __future__ import annotations

import json
import re
from pathlib import Path, PurePosixPath
from typing import TYPE_CHECKING, Any

from cartes.boundary import Check
from cartes.errors import IntegrityError
from cartes.executor import sha256
from cartes.fsutil import sha256_file
from cartes.profile_commands import DECISION_COMMAND, SNAPSHOT_COMMAND, parse_snapshot_transport

if TYPE_CHECKING:
    from cartes.branding import Identity
    from cartes.build import BuildPaths
    from cartes.executor import Executor
    from cartes.runner import Runner
    from cartes.vm import Golden, Guest, VMHost

DRIVER_RELATIVE = "native-tests/profile-import/profile-driver"
CATALOG_FIXTURE = "profile-import-fixture-v1\n"

SNAPSHOT_SCRIPT = r"""
# profile-snapshot-v1
from pathlib import Path
import hashlib,json,stat,sys
root=Path(sys.argv[1])
assert root.is_dir() and not root.is_symlink(), 'invalid profile root'
paths=[root,*sorted(root.rglob('*'))]
assert len(paths)<=100001, 'profile inventory exceeds bound'
rows=[]
for path in paths:
    info=path.lstat()
    assert (stat.S_ISDIR(info.st_mode) or stat.S_ISREG(info.st_mode)), (
        'linked or special profile file')
    is_file=stat.S_ISREG(info.st_mode)
    digest=None
    if is_file:
        digest=hashlib.sha256()
        with path.open('rb') as stream:
            for chunk in iter(lambda:stream.read(65536),b''):digest.update(chunk)
        digest=digest.hexdigest()
    rows.append({'path':str(path.relative_to(root)),'kind':'file' if is_file else 'directory',
                 'mode':stat.S_IMODE(info.st_mode),
                 'size':info.st_size if is_file else 0,'sha256':digest})
print(json.dumps({'schema_version':1,'result':'pass','entries':rows},sort_keys=True))
"""

DECISION_SCRIPT = r"""
# profile-decision-v1
from pathlib import Path
import configparser,hashlib,json,sys
root=Path(sys.argv[1]); decision=sys.argv[2]
assert root.is_dir() and not root.is_symlink(), 'missing product profile'
marker=root/'profile-import.ini'
assert marker.is_file() and not marker.is_symlink(), 'missing import decision'
record=configparser.ConfigParser(); record.read(marker)
assert record['profile-import']['schema-version']=='1', 'unknown import decision schema'
assert record['profile-import']['decision']==decision, 'wrong recorded decision'
if decision=='declined':
    assert {path.name for path in root.iterdir()}=={'profile-import.ini'}, (
        'decline installed upstream files')
elif decision=='imported':
    database=root/'database/cdc.db'; catalog=root/'catalog/owner-import-fixture.txt'
    assert database.is_file() and not database.is_symlink(), 'imported database missing'
    assert hashlib.sha256(database.read_bytes()).hexdigest()==sys.argv[3], (
        'imported database bytes differ')
    assert catalog.is_file() and not catalog.is_symlink(), 'imported user catalog missing'
    assert catalog.read_text()=='profile-import-fixture-v1\n', 'imported catalog bytes differ'
    assert not (root/'skychart.ini').exists(), 'no-INI regression fixture changed'
else:raise AssertionError('unknown import decision')
print(json.dumps({'schema_version':1,'result':'pass','decision':decision},sort_keys=True))
"""


def validate_driver(path: Path) -> Path:
    if (
        path.is_symlink()
        or not path.is_file()
        or not 32 <= path.stat().st_size <= 64 * 1024 * 1024
        or not path.stat().st_mode & 0o111
    ):
        raise IntegrityError("missing or unsafe native profile import driver")
    with path.open("rb") as stream:
        if stream.read(8) != b"\xcf\xfa\xed\xfe\x0c\x00\x00\x01":
            raise IntegrityError("profile import driver is not an arm64 Mach-O")
    return path


def collect(runner: Runner, guest: Executor, paths: BuildPaths) -> None:
    source = paths.src / "build/about-credit/MacOS/profile-driver"
    runner.run(guest.command(["/bin/test", "-f", str(source)]))
    architectures = runner.run(guest.command(["/usr/bin/lipo", "-archs", str(source)])).stdout
    if architectures.split() != ["arm64"]:
        raise IntegrityError("native profile driver has missing or wrong architecture evidence")
    destination = paths.prefix.parent / DRIVER_RELATIVE
    runner.run(guest.command(["/bin/mkdir", "-p", str(destination.parent)]))
    runner.run(guest.command(["/bin/cp", str(source), str(destination)]))
    runner.run(guest.command(["/bin/chmod", "0555", str(destination)]))


def parse_snapshot(text: str) -> dict[str, Any]:
    try:
        document = json.loads(text)
    except ValueError as error:
        raise IntegrityError("unparsed native profile snapshot") from error
    if (
        not isinstance(document, dict)
        or set(document) != {"schema_version", "result", "entries"}
        or type(document["schema_version"]) is not int
        or document["schema_version"] != 1
        or document["result"] != "pass"
        or not isinstance(document["entries"], list)
        or not 1 <= len(document["entries"]) <= 100001
    ):
        raise IntegrityError("missing or invalid native profile snapshot")
    seen = set()
    for entry in document["entries"]:
        if not isinstance(entry, dict) or set(entry) != {"path", "kind", "mode", "size", "sha256"}:
            raise IntegrityError("unparsed native profile inventory entry")
        name = entry["path"]
        if (
            not isinstance(name, str)
            or not name
            or name in seen
            or PurePosixPath(name).is_absolute()
            or ".." in PurePosixPath(name).parts
            or str(PurePosixPath(name)) != name
            or type(entry["mode"]) is not int
            or not 0 <= entry["mode"] <= 0o7777
            or type(entry["size"]) is not int
            or entry["size"] < 0
        ):
            raise IntegrityError("unsafe or duplicate native profile inventory entry")
        seen.add(name)
        if entry["kind"] == "file":
            if not isinstance(entry["sha256"], str) or not re.fullmatch(
                r"[0-9a-f]{64}", entry["sha256"]
            ):
                raise IntegrityError("missing profile file hash")
        elif entry["kind"] != "directory" or entry["size"] != 0 or entry["sha256"] is not None:
            raise IntegrityError("unparsed profile file kind")
    if document["entries"][0]["path"] != "." or document["entries"][0]["kind"] != "directory":
        raise IntegrityError("native profile snapshot lacks its root")
    return document


def _snapshot(runner: Runner, guest: Guest, root: Path) -> dict[str, Any]:
    result = runner.run(guest.command(["/bin/bash", "-c", SNAPSHOT_COMMAND, "sh", str(root)]))
    return parse_snapshot_transport(result.stdout)


def _decision(runner: Runner, guest: Guest, root: Path, decision: str, database_hash: str) -> None:
    result = runner.run(
        guest.command(
            ["/bin/bash", "-c", DECISION_COMMAND, "sh", str(root), decision, database_hash]
        )
    )
    try:
        document = json.loads(result.stdout)
    except ValueError as error:
        raise IntegrityError("unparsed native import decision") from error
    if (
        not isinstance(document, dict)
        or type(document.get("schema_version")) is not int
        or document != {"schema_version": 1, "result": "pass", "decision": decision}
    ):
        raise IntegrityError("native import decision does not match its fixture")


def check(
    host: VMHost,
    clean: Golden,
    version: str,
    candidate: Path,
    baseline: Path,
    driver: Path,
    identity: Identity,
) -> Check:
    import tempfile

    from cartes import vm

    name = "launch.with_existing_upstream_profile"
    validate_driver(driver)
    legacy = identity.constants.get("LegacyDataDirectoryName", "")
    if (
        not legacy
        or legacy in {".", "..", identity.data_directory}
        or PurePosixPath(legacy).name != legacy
        or legacy.strip() != legacy
        or any(ord(c) < 32 or ord(c) == 127 for c in legacy)
    ):
        raise IntegrityError("missing or unsafe legacy profile directory identity")
    runner = host.runner
    previous = vm.GUEST_HOME / "Library/Application Support" / legacy
    target = previous.with_name(identity.data_directory)
    main = identity.applications[0]
    with tempfile.TemporaryDirectory() as temporary:
        archives = {}
        for label, tree in (("upstream", baseline), ("candidate", candidate)):
            archive = Path(temporary) / (label + ".tar")
            vm._tar_tree(tree, archive, tree.name)
            archives[label] = archive
        with vm.build_clone(host, clean, version, graphics=True) as (guest, argv):
            vm._require_boundary(runner, guest, argv)
            for label, archive in archives.items():
                destination = vm.GUEST_TEST / label
                remote = destination / "candidate.tar"
                runner.run(guest.command(["/bin/mkdir", "-p", str(destination)]))
                guest.put(runner, archive, remote)
                if sha256(runner, guest, remote) != sha256_file(archive):
                    raise IntegrityError("profile-test input changed in transfer")
                runner.run(
                    guest.command(["/usr/bin/tar", "-xf", str(remote), "-C", str(destination)])
                )
            remote_driver = vm.GUEST_TEST / "profile-driver"
            guest.put(runner, driver, remote_driver)
            if sha256(runner, guest, remote_driver) != sha256_file(driver):
                raise IntegrityError("profile driver changed in transfer")
            runner.run(guest.command(["/bin/chmod", "0555", str(remote_driver)]))
            try:
                old_app = vm.GUEST_TEST / "upstream" / baseline.name / "skychart.app"
                launched, _ = vm._launch(runner, guest, old_app, "skychart")
                if launched.result != "pass":
                    return Check(name, "fail", "upstream baseline: " + launched.detail)
                runner.run(
                    guest.command(["/usr/bin/pkill", "-KILL", "-x", "skychart"]), check=False
                )
                runner.run(guest.command(["/bin/rm", "-f", str(previous / "skychart.ini")]))
                database = previous / "database/cdc.db"
                exists = runner.run(guest.command(["/bin/test", "-s", str(database)]), check=False)
                if exists.returncode:
                    return Check(name, "fail", "baseline did not create a nonempty database")
                catalog = previous / "catalog/owner-import-fixture.txt"
                writer = 'set -euo pipefail; /bin/mkdir -p "$1"; printf "%s" "$3" > "$2"'
                runner.run(
                    guest.command(
                        [
                            "/bin/bash",
                            "-c",
                            writer,
                            "sh",
                            str(catalog.parent),
                            str(catalog),
                            CATALOG_FIXTURE,
                        ]
                    )
                )
                before = _snapshot(runner, guest, previous)
                database_hash = sha256(runner, guest, database)
                for choice, expected in (("decline", "declined"), ("accept", "imported")):
                    outcome = runner.run(
                        guest.command([str(remote_driver), str(previous), str(target), choice]),
                        check=False,
                    )
                    if (
                        outcome.returncode
                        or outcome.stdout.strip() != "PROFILE_IMPORT result=" + expected
                    ):
                        return Check(
                            name,
                            "fail",
                            "native profile " + choice + " did not produce required evidence",
                        )
                    _decision(runner, guest, target, expected, database_hash)
                    if _snapshot(runner, guest, previous) != before:
                        return Check(
                            name, "fail", "original upstream profile changed after " + choice
                        )
                    if choice == "decline":
                        runner.run(guest.command(["/bin/rm", "-rf", "--", str(target)]))
                app = vm.GUEST_TEST / "candidate" / candidate.name / main.bundle_name
                launched, _ = vm._launch(runner, guest, app, main.executable)
                if launched.result != "pass":
                    return Check(
                        name, "fail", "imported upstream database, no INI; " + launched.detail
                    )
                trace = runner.run(
                    guest.command(["/bin/cat", str(target / "cdc_trace.txt")]), check=False
                )
                revision = re.search(
                    r"Program version\s*:\s*" + re.escape(version) + r" g([0-9a-f]{12})(?:\s|$)",
                    trace.stdout,
                )
                if trace.returncode or revision is None:
                    return Check(
                        name, "fail", "private-profile trace lacks expected build revision"
                    )
                if _snapshot(runner, guest, previous) != before:
                    return Check(name, "fail", "candidate changed the original upstream profile")
                return Check(
                    name,
                    "pass",
                    "explicit decline copied nothing; acceptance preserved database/catalog bytes; "
                    "original profile unchanged; imported database without INI; trace revision "
                    + version
                    + " g"
                    + revision.group(1),
                )
            finally:
                for process in ("skychart", main.executable):
                    runner.run(
                        guest.command(["/usr/bin/pkill", "-KILL", "-x", process]), check=False
                    )
