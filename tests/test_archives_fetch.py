from __future__ import annotations

import io
import subprocess
import tarfile
import zipfile
from pathlib import Path

import pytest

from cartes import archives, fetch
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file
from cartes.locks import GitSource, Patch, VendoredBinary
from tests.fakes import FakeRunner


def _tar(path: Path, members: list[tarfile.TarInfo], data: bytes = b"x") -> str:
    with tarfile.open(path, "w:gz") as tf:
        for m in members:
            tf.addfile(m, io.BytesIO(data) if m.isfile() else None)
    return sha256_file(path)


def _file(name: str) -> tarfile.TarInfo:
    info = tarfile.TarInfo(name)
    info.size = 1
    return info


def test_safe_extract_valid(tmp_path: Path) -> None:
    arc = tmp_path / "a.tgz"
    digest = _tar(arc, [_file("pkg/a.txt"), _file("pkg/b/c.txt")])
    names = archives.safe_extract(arc, tmp_path / "out", digest)
    assert names == ["pkg/a.txt", "pkg/b/c.txt"]
    assert (tmp_path / "out/pkg/b/c.txt").read_bytes() == b"x"


@pytest.mark.parametrize("name", ["../evil", "/etc/evil", "a/../../evil", "a\\b"])
def test_safe_extract_rejects_traversal(tmp_path: Path, name: str) -> None:
    arc = tmp_path / "a.tgz"
    digest = _tar(arc, [_file(name)])
    with pytest.raises(IntegrityError):
        archives.safe_extract(arc, tmp_path / "out", digest)
    assert not (tmp_path / "evil").exists()


@pytest.mark.parametrize(
    "kind", [tarfile.SYMTYPE, tarfile.LNKTYPE, tarfile.CHRTYPE, tarfile.FIFOTYPE]
)
def test_safe_extract_rejects_links_and_devices(tmp_path: Path, kind: bytes) -> None:
    info = tarfile.TarInfo("pkg/link")
    info.type = kind
    info.linkname = "/etc/passwd"
    arc = tmp_path / "a.tgz"
    digest = _tar(arc, [_file("pkg/ok"), info])
    with pytest.raises(IntegrityError, match="unsupported member"):
        archives.safe_extract(arc, tmp_path / "out", digest)
    assert not (tmp_path / "out" / "pkg" / "ok").exists(), "nothing may be written"


def test_safe_extract_verifies_hash_first(tmp_path: Path) -> None:
    arc = tmp_path / "a.tgz"
    _tar(arc, [_file("pkg/a")])
    with pytest.raises(IntegrityError, match="hash mismatch"):
        archives.safe_extract(arc, tmp_path / "out", "0" * 64)
    assert not (tmp_path / "out").exists() or not any((tmp_path / "out").iterdir())


def test_zip_traversal_and_symlink(tmp_path: Path) -> None:
    arc = tmp_path / "a.zip"
    with zipfile.ZipFile(arc, "w") as zf:
        zf.writestr("../evil", "x")
    with pytest.raises(IntegrityError):
        archives.safe_extract(arc, tmp_path / "out", sha256_file(arc))
    arc2 = tmp_path / "b.zip"
    with zipfile.ZipFile(arc2, "w") as zf:
        info = zipfile.ZipInfo("link")
        info.external_attr = 0o120777 << 16
        zf.writestr(info, "/etc/passwd")
    with pytest.raises(IntegrityError, match="unsupported member"):
        archives.safe_extract(arc2, tmp_path / "out2", sha256_file(arc2))


def test_download_rejects_http_and_changed_bytes(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    with pytest.raises(IntegrityError, match="non-HTTPS"):
        archives.download("http://example.com/x", tmp_path / "x", "0" * 64)

    class Resp(io.BytesIO):
        def __enter__(self) -> Resp:
            return self

        def __exit__(self, *a: object) -> None:
            pass

    monkeypatch.setattr(
        "cartes.archives.urllib.request.urlopen", lambda *a, **k: Resp(b"changed upstream")
    )
    with pytest.raises(IntegrityError, match="hash mismatch"):
        archives.download("https://example.com/x", tmp_path / "x", "0" * 64)
    assert not (tmp_path / "x").exists()
    assert not (tmp_path / "x.partial").exists()


SRC = GitSource(
    "skychart",
    "https://github.com/pchev/skychart.git",
    "refs/tags/4.3-5054",
    "b" * 40,
    ("gpl.txt",),
)


def test_fetch_rejects_moved_ref(tmp_path: Path) -> None:
    runner = FakeRunner().on(
        "git",
        fn=lambda a: (
            0,
            f"{'c' * 40}\trefs/tags/4.3-5054\n{'d' * 40}\trefs/tags/4.3-5054^{{}}\n",
            "",
        ),
    )
    with pytest.raises(IntegrityError, match="now resolves to"):
        fetch.fetch_git(runner, SRC, tmp_path / "src")
    assert not runner.called("fetch")


def test_fetch_rejects_missing_ref(tmp_path: Path) -> None:
    runner = FakeRunner().on("git", out="")
    with pytest.raises(IntegrityError, match="no longer has ref"):
        fetch.fetch_git(runner, SRC, tmp_path / "src")


def test_fetch_rejects_wrong_head_and_dirty_tree(tmp_path: Path) -> None:
    def git(argv: list[str]) -> tuple[int, str, str]:
        if "ls-remote" in argv:
            return 0, f"{'b' * 40}\trefs/tags/4.3-5054^{{}}\n", ""
        if "rev-parse" in argv:
            return 0, "e" * 40 + "\n", ""
        return 0, "", ""

    with pytest.raises(IntegrityError, match="expected"):
        fetch.fetch_git(FakeRunner().on("git", fn=git), SRC, tmp_path / "s1")

    def dirty(argv: list[str]) -> tuple[int, str, str]:
        if "rev-parse" in argv:
            return 0, "b" * 40, ""
        if "status" in argv:
            return 0, "?? injected.sh\n", ""
        return git(argv)

    with pytest.raises(IntegrityError, match="not pristine"):
        fetch.fetch_git(FakeRunner().on("git", fn=dirty), SRC, tmp_path / "s2")


def test_git_hooks_disabled(tmp_path: Path) -> None:
    runner = FakeRunner().on(
        "git",
        fn=lambda a: (
            0,
            "b" * 40
            if "rev-parse" in a
            else f"{'b' * 40}\trefs/tags/4.3-5054\n"
            if "ls-remote" in a
            else "",
            "",
        ),
    )
    fetch.fetch_git(runner, SRC, tmp_path / "s")
    assert all("core.hooksPath=/dev/null" in c for c in runner.calls)
    assert all(e is not None and e["GIT_CONFIG_GLOBAL"] == "/dev/null" for e in runner.envs)


def test_vendored_binary_changed(tmp_path: Path) -> None:
    (tmp_path / "data").mkdir()
    (tmp_path / "data" / "lib.tgz").write_bytes(b"new")
    vb = VendoredBinary("skychart", "data/lib.tgz", "0" * 64, "arm64")
    with pytest.raises(IntegrityError, match="vendored binary changed"):
        fetch.verify_vendored((vb,), {"skychart": tmp_path})
    with pytest.raises(IntegrityError, match="missing"):
        fetch.verify_vendored(
            (VendoredBinary("skychart", "nope", "0" * 64, "arm64"),), {"skychart": tmp_path}
        )


def test_patch_set_must_match_lock(tmp_path: Path) -> None:
    (tmp_path / "0001-fix.patch").write_text("x")
    with pytest.raises(IntegrityError, match="untracked"):
        fetch.check_patch_set((), tmp_path)
    with pytest.raises(IntegrityError, match="hash"):
        fetch.check_patch_set((Patch("0001-fix.patch", "0" * 64, "skychart"),), tmp_path)
    fetch.check_patch_set(
        (Patch("0001-fix.patch", sha256_file(tmp_path / "0001-fix.patch"), "skychart"),), tmp_path
    )


def _git_repo(path: Path) -> str:
    path.mkdir()

    def g(*a: str) -> str:
        return subprocess.run(
            ["git", "-c", "user.name=t", "-c", "user.email=t@example.com", *a],
            cwd=path,
            check=True,
            capture_output=True,
            text=True,
        ).stdout.strip()

    g("init", "-q")
    (path / "a.txt").write_text("one\n")
    g("add", ".")
    g("commit", "-qm", "init")
    return g("rev-parse", "HEAD")


def test_patches_apply_in_order_and_failures_stop(tmp_path: Path) -> None:
    from cartes.runner import SubprocessRunner

    tree = tmp_path / "src"
    _git_repo(tree)
    pdir = tmp_path / "patches"
    pdir.mkdir()
    (pdir / "0001-a.patch").write_text("--- a/a.txt\n+++ b/a.txt\n@@ -1 +1 @@\n-one\n+two\n")
    (pdir / "0002-b.patch").write_text("--- a/a.txt\n+++ b/a.txt\n@@ -1 +1 @@\n-two\n+three\n")
    patches = tuple(
        Patch(n, sha256_file(pdir / n), "skychart") for n in ("0001-a.patch", "0002-b.patch")
    )
    fetch.apply_patches(SubprocessRunner(), patches, pdir, "skychart", tree)
    assert (tree / "a.txt").read_text() == "three\n"
    with pytest.raises(Exception, match="failed"):
        fetch.apply_patches(SubprocessRunner(), patches[:1], pdir, "skychart", tree)


def test_snapshots_are_deterministic(tmp_path: Path) -> None:
    from cartes.runner import SubprocessRunner

    tree = tmp_path / "src"
    commit = _git_repo(tree)
    a = fetch.git_snapshot(SubprocessRunner(), tree, commit, "p", tmp_path / "a.tar.gz")
    b = fetch.git_snapshot(SubprocessRunner(), tree, commit, "p", tmp_path / "b.tar.gz")
    assert a == b
    t1 = fetch.tree_tarball(tree, tmp_path / "t1.tar", "s")
    t2 = fetch.tree_tarball(tree, tmp_path / "t2.tar", "s")
    assert t1 == t2
    with tarfile.open(tmp_path / "t1.tar") as tf:
        assert all(not n.startswith("s/.git") for n in tf.getnames())


def test_tree_tarball_rejects_escaping_symlink(tmp_path: Path) -> None:
    tree = tmp_path / "src"
    tree.mkdir()
    (tree / "evil").symlink_to("/etc/passwd")
    with pytest.raises(IntegrityError, match="symlink escapes"):
        fetch.tree_tarball(tree, tmp_path / "t.tar", "s")
