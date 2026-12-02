from __future__ import annotations

import gzip
import io
import os
import subprocess
import tarfile
from dataclasses import replace
from pathlib import Path

import pytest

from cartes import locks, package, sourcebundle, upstream
from cartes.errors import CartesError, IntegrityError
from tests.fakes import FakeRunner

TAGS = (
    f"{'1' * 40}\trefs/tags/4.3-5054\n{'b' * 40}\trefs/tags/4.3-5054^{{}}\n"
    f"{'2' * 40}\trefs/tags/4.3-999\n{'3' * 40}\trefs/tags/V42\n"
)


def test_latest_tag_numeric_ordering() -> None:
    r = FakeRunner().on("git", "ls-remote", out=TAGS)
    assert upstream.latest_tag(r, "https://x/y.git") == ("refs/tags/4.3-5054", "b" * 40)


def test_no_update_when_current(repo_root: Path) -> None:
    lock = locks.load_upstream(repo_root)
    lock = replace(
        lock,
        sources=(replace(lock.source("skychart"), ref="refs/tags/4.3-5054"),),
        raw={k: v for k, v in lock.raw.items() if k != "based_on"},
    )
    src = lock.source("skychart")
    r = FakeRunner().on("git", "ls-remote", out=f"x\t{src.ref}\n{src.commit}\t{src.ref}^{{}}\n")
    assert upstream.propose(r, lock) is None


def test_moved_tag_is_flagged(repo_root: Path) -> None:
    lock = locks.load_upstream(repo_root)
    lock = replace(
        lock,
        sources=(replace(lock.source("skychart"), ref="refs/tags/4.3-5054"),),
        raw={k: v for k, v in lock.raw.items() if k != "based_on"},
    )
    src = lock.source("skychart")
    r = FakeRunner().on("git", "ls-remote", out=f"{'c' * 40}\t{src.ref}\n")
    with pytest.raises(CartesError, match="was moved"):
        upstream.propose(r, lock)


def test_source_archive_and_checksums(tmp_path: Path) -> None:
    snapshots = {}
    for key, required in sourcebundle.REQUIRED.items():
        path = tmp_path / (key.replace(":", "-") + ".tar.gz")
        with tarfile.open(path, "w:gz") as archive:
            for name in required:
                item = tarfile.TarInfo("source/" + name)
                item.size = 1
                archive.addfile(item, io.BytesIO(b"x"))
        snapshots[key] = path
    snap = snapshots["skychart"]
    pkg = tmp_path / "cartes-packaging.tar.gz"
    pkg.write_bytes(b"pkg")
    notices = tmp_path / "NOTICES.txt"
    notices.write_text("GPL")
    out = package.source_archive(tmp_path / "src.tar.gz", "4.3-5054-c1", snapshots, pkg, notices)
    with tarfile.open(out) as tf:
        names = sorted(tf.getnames())
    prefix = "cartes-du-ciel-4.3-5054-c1-source"
    assert names == sorted(
        [
            f"{prefix}/LICENSE-NOTICES.txt",
            f"{prefix}/SOURCE-MANIFEST.json",
            f"{prefix}/packaging/cartes-packaging.tar.gz",
            *(f"{prefix}/upstream/{path.name}" for path in snapshots.values()),
        ]
    )
    first = out.read_bytes()
    with gzip.GzipFile(fileobj=io.BytesIO(first)) as compressed:
        compressed.read(1)
        assert compressed.mtime == 0
    package.source_archive(tmp_path / "src.tar.gz", "4.3-5054-c1", snapshots, pkg, notices)
    assert out.read_bytes() == first, "source archive must be reproducible"
    with pytest.raises(IntegrityError, match="mismatch"):
        package.check_source_archive(out, prefix, {f"{prefix}/missing"})
    sums = package.checksums([snap, notices], tmp_path / "SUMS")
    assert sums.read_text().splitlines()[0].endswith("  NOTICES.txt")


def test_license_notices_include_every_license_file(repo_root: Path, tmp_path: Path) -> None:
    lock = locks.load_upstream(repo_root)
    trees = {source.name: tmp_path / source.name for source in lock.sources}
    licenses = [trees[source.name] / rel for source in lock.sources for rel in source.license_files]
    for path in licenses:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(f"TEXT OF {path.relative_to(tmp_path)}")
    text = package.license_notices(lock, trees)
    for path in licenses:
        assert f"TEXT OF {path.relative_to(tmp_path)}" in text
    for source in lock.raw["archives"]:
        assert source["name"] in text and source["sha256"] in text and source["license"] in text
    assert "xplanet" in text and "UNRESOLVED" not in text
    from dataclasses import replace

    raw = {
        **lock.raw,
        "vendored_binaries": [
            {
                "path": "test-only.tgz",
                "contents": "inert synthetic fixture",
                "license": "GPL-2.0-or-later",
                "corresponding_source": "UNRESOLVED: source needed",
            }
        ],
    }
    unresolved = package.license_notices(replace(lock, raw=raw), trees)
    assert "UNRESOLVED: source needed" in unresolved


# ------------------------------------------------------------------ shell scripts

ROOT = Path(__file__).resolve().parents[1]


def _sh(args: list[str], env_file: Path | None = None) -> subprocess.CompletedProcess[str]:
    env = {"PATH": os.environ["PATH"], "HOME": os.environ.get("HOME", "/tmp")}
    if env_file:
        env["CARTES_ENV_FILE"] = str(env_file)
    return subprocess.run(
        ["bash", *args], cwd=ROOT, env=env, capture_output=True, text=True, check=False
    )


def test_release_rejects_unknown_stage() -> None:
    res = _sh(["scripts/release.sh", "deploy-everything"], env_file=Path("/nonexistent"))
    assert res.returncode != 0 and "unknown stage" in res.stderr


def test_stage_scripts_require_version() -> None:
    for script in ("fetch", "build", "sign", "notarize", "verify", "publish"):
        res = _sh([f"scripts/{script}.sh"], env_file=Path("/nonexistent"))
        assert res.returncode == 2, script
        assert "usage" in res.stderr


def test_vm_script_usage_and_unknown_command() -> None:
    res = _sh(["scripts/vm.sh"], env_file=Path("/nonexistent"))
    assert res.returncode == 2 and "provision" in res.stderr
    res = _sh(["scripts/vm.sh", "destroy-everything"], env_file=Path("/nonexistent"))
    assert res.returncode != 0 and "unknown command" in res.stderr


def test_env_file_is_parsed_not_executed(tmp_path: Path) -> None:
    marker = tmp_path / "pwned"
    env_file = tmp_path / ".env"
    env_file.write_text(f'CARTES_TEAM_ID="$(touch {marker})"\n')
    probe = tmp_path / "probe.sh"
    probe.write_text(f'source "{ROOT}/scripts/lib.sh"\nprintf "%s" "$CARTES_TEAM_ID"\n')
    res = _sh([str(probe)], env_file=env_file)
    assert res.returncode == 0, res.stderr
    assert res.stdout == f"$(touch {marker})"
    assert not marker.exists()


@pytest.mark.parametrize("line", ["rm -rf /", "PATH=/tmp/evil", "export CARTES_X=1"])
def test_env_file_rejects_non_cartes_lines(tmp_path: Path, line: str) -> None:
    env_file = tmp_path / ".env"
    env_file.write_text(line + "\n")
    res = _sh(["scripts/release.sh", "status", "--version", "x"], env_file=env_file)
    assert res.returncode != 0 and "invalid line" in res.stderr


def test_scripts_stop_on_first_error() -> None:
    for script in sorted((ROOT / "scripts").glob("*.sh")):
        text = script.read_text()
        assert "set -euo pipefail" in text or 'source "$(dirname "$0")/lib.sh"' in text, script


def test_fork_upstream_tag_requires_reviewed_merge(repo_root: Path) -> None:
    lock = locks.load_upstream(repo_root)
    r = FakeRunner().on("git", "ls-remote", out=f"{'d' * 40}\trefs/tags/4.3-6000\n")
    with pytest.raises(CartesError, match="reviewed fork merge"):
        upstream.propose(r, lock)
    assert r.calls[0][-1] == lock.raw["based_on"]["url"]


def test_fork_upstream_base_is_current(repo_root: Path) -> None:
    lock = locks.load_upstream(repo_root)
    base = lock.raw["based_on"]
    r = FakeRunner().on("git", "ls-remote", out=f"{base['commit']}\t{base['ref']}\n")
    assert upstream.propose(r, lock) is None
    assert r.calls[0][-1] == base["url"]
