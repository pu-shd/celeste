from __future__ import annotations

from contextlib import contextmanager
from pathlib import Path
from types import SimpleNamespace
from typing import Any, cast

import pytest

from cartes import vm
from cartes.boundary import Check
from cartes.fsutil import sha256_file
from tests.fakes import FakeRunner


@pytest.mark.parametrize(
    "mode",
    ["pass", "baseline_exit", "candidate_exit", "missing_db", "blank_revision", "missing_trace"],
)
def test_existing_upstream_profile_check_uses_guest_only_and_fails_closed(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, mode: str
) -> None:
    transferred: dict[Path, Path] = {}

    class Guest:
        def command(self, argv: list[str]) -> list[str]:
            # every guest command runs under the guest's /usr/bin/timeout
            assert argv[:3] == ["/usr/bin/timeout", "-k", "5"], argv
            return ["guest", *argv[4:]]

        def put(self, runner: Any, source: Path, destination: Path, *, timeout: float) -> None:
            assert timeout <= 300
            transferred[destination] = source

    guest = Guest()
    runner = (
        FakeRunner()
        .on("guest", "/bin/mkdir")
        .on("guest", "/usr/bin/tar")
        .on("guest", "/usr/bin/pkill")
        .on("guest", "/bin/rm")
    )
    runner.on("guest", "/bin/test", "-s", rc=1 if mode == "missing_db" else 0)
    runner.on(
        "guest",
        "/bin/cat",
        rc=1 if mode == "missing_trace" else 0,
        out="Program version : "
        + ("4.3-" if mode == "blank_revision" else "4.3-5054-c72 g" + "a" * 12)
        + "\n",
    )
    host = SimpleNamespace(runner=runner)

    @contextmanager
    def clone(*args: Any, **kwargs: Any) -> Any:
        yield guest, ["tart", "run", "cartes-build-test"]

    launches: list[Path] = []

    def launch(runner: Any, guest: Any, app: Path, process: str) -> tuple[Check, str | None]:
        launches.append(app)
        failed = (len(launches) == 1 and mode == "baseline_exit") or (
            len(launches) == 2 and mode == "candidate_exit"
        )
        return Check(
            "launch.skychart",
            "fail" if failed else "pass",
            "exited" if failed else "running after20s",
        ), None if failed else "123"

    monkeypatch.setattr(vm, "build_clone", clone)
    monkeypatch.setattr(vm, "_require_boundary", lambda *args: None)
    monkeypatch.setattr(vm, "_launch", launch)
    monkeypatch.setattr(
        vm, "_tar_tree", lambda tree, destination, name: destination.write_bytes(str(tree).encode())
    )
    monkeypatch.setattr(
        vm, "_guest_sha256", lambda runner, guest, path: sha256_file(transferred[path])
    )
    baseline, candidate = tmp_path / "upstream", tmp_path / "candidate"
    result = vm.existing_profile_test(
        cast(vm.VMHost, host),
        cast(vm.Golden, SimpleNamespace(name="cartes-clean-fixture")),
        "4.3-5054-c72",
        candidate,
        baseline,
    )
    assert result.name == "launch.with_existing_upstream_profile"
    assert result.result == ("pass" if mode == "pass" else "fail")
    assert all(call[0] == "guest" for call in runner.calls)
    if mode == "pass":
        assert len(launches) == 2
        assert runner.called("/bin/test", "-s")
        assert runner.called("/bin/rm", "-f")


def test_missing_upstream_baseline_fails_instead_of_skipping(tmp_path: Path) -> None:
    from cartes import stages
    from cartes.errors import IntegrityError

    ctx = SimpleNamespace(
        repo_root=tmp_path, env={"CARTES_SIGN_ROOT": str(tmp_path / "sign")}, arch="arm64"
    )
    (tmp_path / "config").mkdir()
    (tmp_path / "config/upstream-profile-baseline.json").write_text(
        '{"version":"4.3-5054-c2","entries_sha256":"' + "a" * 64 + '"}'
    )
    with pytest.raises(IntegrityError, match="baseline"):
        stages.upstream_profile_baseline(cast(stages.Context, ctx))


@pytest.mark.parametrize("tampered", [False, True])
def test_upstream_baseline_is_pinned_and_rechecks_installed_bytes(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, tampered: bool
) -> None:
    import hashlib
    import json

    from cartes import inventory, stages
    from cartes.errors import IntegrityError

    work = tmp_path / "sign/4.3-5054-c2/arm64"
    candidate = work / "candidate/Cartes du Ciel"
    candidate.mkdir(parents=True)
    (candidate / "test.txt").write_text("upstream fixture")
    manifest = work / "candidate-manifest.json"
    inventory.write_manifest(candidate, inventory.scan(candidate), manifest, {"kind": "candidate"})
    entries = json.loads(manifest.read_text())["entries"]
    digest = hashlib.sha256(
        json.dumps(entries, sort_keys=True, separators=(",", ":")).encode()
    ).hexdigest()
    (tmp_path / "config").mkdir()
    (tmp_path / "config/upstream-profile-baseline.json").write_text(
        json.dumps({"version": "4.3-5054-c2", "entries_sha256": digest})
    )
    ctx = cast(
        stages.Context,
        SimpleNamespace(
            repo_root=tmp_path, env={"CARTES_SIGN_ROOT": str(tmp_path / "sign")}, arch="arm64"
        ),
    )
    if tampered:
        (candidate / "test.txt").write_text("changed")
        with pytest.raises(IntegrityError, match="differs"):
            stages.upstream_profile_baseline(ctx)
    else:
        assert stages.upstream_profile_baseline(ctx) == candidate
