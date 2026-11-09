from __future__ import annotations

import hashlib
import io
import tarfile
from pathlib import Path
from typing import Any

import pytest

from cartes.errors import IntegrityError
from cartes.svn_snapshot import materialize


def recipe() -> dict[str, Any]:
    content = b"inert source fixture; never executed\n"
    return {
        "schema_version": 1,
        "revision": 224,
        "base_url": "https://svn.code.sf.net/p/xplanet/code/!svn/bc/224/trunk/",
        "files": [
            {
                "path": "src/example.cpp",
                "sha256": hashlib.sha256(content).hexdigest(),
                "size": len(content),
            }
        ],
    }


def loader(_url: str, dest: Path, _sha: str) -> Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(b"inert source fixture; never executed\n")
    return dest


def test_snapshot_is_deterministic_and_contains_only_original_bytes(tmp_path: Path) -> None:
    one = tmp_path / "one.tar"
    two = tmp_path / "two.tar"
    digest = materialize(recipe(), tmp_path / "cache", one, load=loader)
    assert materialize(recipe(), tmp_path / "cache", two, load=loader) == digest
    assert one.read_bytes() == two.read_bytes()
    assert one.read_bytes().startswith(b"xplanet-r224/src/example.cpp\x00")
    with tarfile.open(fileobj=io.BytesIO(one.read_bytes())) as archive:
        assert archive.getnames() == ["xplanet-r224/src/example.cpp"]
        member = archive.getmembers()[0]
        stream = archive.extractfile(member)
        assert stream is not None and stream.read() == b"inert source fixture; never executed\n"
        assert member.mode == 0o644 and member.uid == member.gid == member.mtime == 0


@pytest.mark.parametrize(
    "change", ["revision", "host", "path", "duplicate", "hash", "size", "empty"]
)
def test_snapshot_rejects_unpinned_unsafe_changed_or_empty_inputs(
    tmp_path: Path, change: str
) -> None:
    data = recipe()
    if change == "revision":
        data["revision"] = "HEAD"
    elif change == "host":
        data["base_url"] = "https://other.test/trunk/"
    elif change == "path":
        data["files"][0]["path"] = "../escape"
    elif change == "duplicate":
        data["files"] *= 2
    elif change == "hash":
        data["files"][0]["sha256"] = "0" * 64
    elif change == "size":
        data["files"][0]["size"] += 1
    elif change == "empty":
        data["files"] = []
    with pytest.raises(IntegrityError):
        materialize(data, tmp_path / "cache", tmp_path / "out.tar", load=loader)
    assert not (tmp_path / "out.tar").exists()


def test_fetch_preserves_verified_svn_snapshot_in_corresponding_source(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    import json

    from cartes import fetch
    from cartes.locks import Archive

    data = recipe()
    checksum = materialize(data, tmp_path / "initial-cache", tmp_path / "original.tar", load=loader)
    data.update(source_url=data["base_url"], sha256=checksum)
    root = tmp_path / "trees"
    recorded = root / "skychart/data/native/xplanet.json"
    recorded.parent.mkdir(parents=True)
    recorded.write_text(json.dumps(data))
    item = Archive(
        "xplanet",
        data["base_url"],
        "svn-r224",
        checksum,
        "skychart/native-sources/xplanet",
        "svn-snapshot",
        "skychart/data/native/xplanet.json",
        hashlib.sha256(recorded.read_bytes()).hexdigest(),
    )

    def reconstruct(plan: dict[str, Any], cache: Path, output: Path) -> str:
        return materialize(plan, cache, output, load=loader)

    monkeypatch.setattr(fetch, "materialize_svn", reconstruct)
    assert fetch.fetch_archives((item,), tmp_path / "cache", root) == {"xplanet": checksum}
    source = root / "skychart/native-sources/xplanet/xplanet-r224/src/example.cpp"
    assert source.read_bytes() == b"inert source fixture; never executed\n"
    snapshots = fetch.archive_source_snapshots((item,), tmp_path / "cache", tmp_path / "snapshots")
    assert snapshots["xplanet"].name == "xplanet-svn-r224.tar"
    assert snapshots["xplanet"].read_bytes() == (tmp_path / "original.tar").read_bytes()
    recorded.write_text("{}")
    with pytest.raises(IntegrityError, match="recipe hash"):
        fetch.fetch_archives((item,), tmp_path / "cache", root)
