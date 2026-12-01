from __future__ import annotations

import io
import tarfile
from pathlib import Path
from typing import Any

import pytest

from cartes import locks, package
from cartes.errors import IntegrityError
from cartes.locks import GitSource, UpstreamLock
from cartes.runner import Runner


def _snapshot(path: Path, names: tuple[str, ...]) -> Path:
    with tarfile.open(path, "w:gz") as archive:
        for name in names:
            payload = b"inert source fixture\n"
            item = tarfile.TarInfo("source/" + name)
            item.size = len(payload)
            archive.addfile(item, io.BytesIO(payload))
    return path


def test_complete_source_rejects_missing_compiler(tmp_path: Path) -> None:
    snap = _snapshot(tmp_path / "skychart.tar.gz", ("cdc.lpr",))
    pkg = _snapshot(tmp_path / "packaging.tar.gz", ("upstream.lock.json",))
    notices = tmp_path / "NOTICES.txt"
    notices.write_text("Synthetic license notices\n")
    with pytest.raises(IntegrityError, match="required source components"):
        package.source_archive(
            tmp_path / "source.tar.gz", "4.3-5054-c1", {"skychart": snap}, pkg, notices
        )


def test_source_checker_rejects_duplicate_archive_member(tmp_path: Path) -> None:
    path = tmp_path / "duplicate.tar.gz"
    prefix = "source"
    name = prefix + "/LICENSE-NOTICES.txt"
    with tarfile.open(path, "w:gz") as archive:
        for _ in range(2):
            item = tarfile.TarInfo(name)
            item.size = 1
            archive.addfile(item, io.BytesIO(b"x"))
    with pytest.raises(IntegrityError, match="duplicate"):
        package.check_source_archive(path, prefix, {name})


def test_complete_source_rejects_missing_pipeline(tmp_path: Path) -> None:
    from cartes import sourcebundle

    snapshots = {}
    for key, required in sourcebundle.REQUIRED.items():
        names = tuple(n for n in required if n != "tools/data_pipeline/earthmaps.py")
        snapshots[key] = _snapshot(tmp_path / (key.replace(":", "-") + ".tar.gz"), names)
    pkg = _snapshot(tmp_path / "packaging.tar.gz", ("upstream.lock.json",))
    notices = tmp_path / "NOTICES.txt"
    notices.write_text("Synthetic license notices\n")
    with pytest.raises(IntegrityError, match="lacks required files"):
        package.source_archive(tmp_path / "source.tar.gz", "4.3-5054-c1", snapshots, pkg, notices)


def test_prepare_retains_locked_fpc_and_complete_bundle(
    repo_copy: Path, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    from cartes import fetch, gitcheck, rights_review, sourcebundle, stages
    from tests.fakes import FakeRunner

    checked: list[tuple[str, str, bool]] = []

    def fetch_git(
        runner: Runner, source: GitSource, destination: Path, *, check_remote_ref: bool = True
    ) -> None:
        destination.mkdir(parents=True, exist_ok=True)
        for name in source.license_files:
            target = destination / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text("Original license fixture\n")
        checked.append((source.name, source.commit, check_remote_ref))

    def fetch_all(runner: Runner, lock: UpstreamLock, repo: Path, prep: Path) -> dict[str, Path]:
        from tests.test_legal_assets import fixture as legal_fixture

        tree = legal_fixture(prep) / "skychart"
        return {"skychart": tree}

    def snapshot(runner: Runner, tree: Path, commit: str, prefix: str, destination: Path) -> str:
        from cartes.fsutil import sha256_file

        paths = ("LICENSE", "Sparkle/SPUStandardUpdaterController.h")
        _snapshot(destination, sourcebundle.REQUIRED.get(tree.name, paths))
        return sha256_file(destination)

    def archives(locked: Any, cache: Path, snapshots: Path) -> dict[str, Path]:
        return {
            name.removeprefix("archive:"): _snapshot(
                snapshots / (name.replace(":", "-") + ".tar.gz"), required
            )
            for name, required in sourcebundle.REQUIRED.items()
            if name.startswith("archive:")
        }

    monkeypatch.setattr(fetch, "fetch_all", fetch_all)
    monkeypatch.setattr(rights_review, "check", lambda root: {"installed_data_files": 1})
    monkeypatch.setattr(fetch, "fetch_git", fetch_git)
    monkeypatch.setattr(fetch, "git_snapshot", snapshot)
    monkeypatch.setattr(fetch, "fetch_archives", lambda *args: {})
    monkeypatch.setattr(fetch, "archive_source_snapshots", archives)
    monkeypatch.setattr(fetch, "apply_patches", lambda *args: None)
    monkeypatch.setattr(
        fetch, "tree_tarball", lambda tree, out, prefix: out.write_bytes(b"fixture")
    )
    monkeypatch.setattr(
        gitcheck,
        "packaging_snapshot",
        lambda runner, repo, commit, out: _snapshot(out, ("upstream.lock.json",)),
    )
    monkeypatch.setattr(package, "license_notices", lambda *args: "Original license fixture\n")
    env = {"CARTES_STATE_ROOT": str(tmp_path / "state"), "CARTES_SIGN_ROOT": str(tmp_path / "sign")}
    runner = FakeRunner().on("git", "rev-parse", "HEAD", out="a" * 40 + "\n")
    version = locks.load_upstream(repo_copy).upstream_version + "-c1"
    ctx = stages.Context(repo_copy, runner, env, version)
    data = stages.prepare(ctx, provisional=True)
    compiler = next(row for row in data["sources"] if row["name"] == "fpc")
    assert checked[-1] == ("fpc", compiler["commit"], False)
    with ctx.store().open() as state:
        assert state.output("prepared", "snapshot:fpc").is_file()
        assert state.output("prepared", "snapshot:sparkle").is_file()
        assert state.output("prepared", "source_archive").is_file()


@pytest.mark.parametrize(
    "omitted",
    [
        "tools/data_pipeline/gaia_density.py",
        "tools/data_pipeline/planet_textures.py",
        "data/sources/gaia-dr3-density-order6.csv",
        "data/sources/planets/mercury.jpg",
        "data/sources/freefont/fonts-freefont_20120503.orig.tar.xz",
    ],
)
def test_source_archive_rejects_missing_preferred_regeneration_inputs(
    tmp_path: Path, omitted: str
) -> None:
    from cartes import sourcebundle

    snapshots = {}
    for key, required in sourcebundle.REQUIRED.items():
        names = tuple(name for name in required if name != omitted)
        snapshots[key] = _snapshot(tmp_path / (key.replace(":", "-") + ".tar.gz"), names)
    pkg = _snapshot(tmp_path / "packaging.tar.gz", ("upstream.lock.json",))
    notices = tmp_path / "NOTICES.txt"
    notices.write_text("Full original legal fixture")
    with pytest.raises(IntegrityError, match="lacks required files"):
        package.source_archive(tmp_path / "complete.tar.gz", "4.3-5054-c1", snapshots, pkg, notices)


def test_empty_required_source_is_not_complete_corresponding_source(tmp_path: Path) -> None:
    from cartes import sourcebundle

    snapshots = {}
    for key, required in sourcebundle.REQUIRED.items():
        path = tmp_path / (key.replace(":", "-") + ".tar.gz")
        with tarfile.open(path, "w:gz") as archive:
            for name in required:
                content = b"" if name == "compiler/pp.pas" else b"inert source fixture"
                info = tarfile.TarInfo("source/" + name)
                info.size = len(content)
                archive.addfile(info, io.BytesIO(content))
        snapshots[key] = path
    pkg = _snapshot(tmp_path / "packaging.tar.gz", ("upstream.lock.json",))
    notices = tmp_path / "NOTICES.txt"
    notices.write_text("Full original legal fixture")
    with pytest.raises(IntegrityError, match="empty required"):
        package.source_archive(tmp_path / "complete.tar.gz", "4.3-5054-c1", snapshots, pkg, notices)
