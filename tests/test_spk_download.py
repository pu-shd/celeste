# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import io
from pathlib import Path
from typing import Any
from unittest.mock import patch

import pytest

from cartes.spk_download import range_loader
from cartes.spk_subset import SpkError


class Response(io.BytesIO):
    status = 206
    url = "https://example.invalid/kernel.bsp"

    def __init__(self, data: bytes, content_range: str):
        super().__init__(data)
        self.headers = {"Content-Range": content_range, "Content-Encoding": "identity"}

    def geturl(self) -> str:
        return self.url


def part() -> dict[str, Any]:
    return {"offset": 100, "size": 4, "sha256": hashlib.sha256(b"abcd").hexdigest()}


def test_verified_range_and_cache(tmp_path: Path) -> None:
    response = Response(b"abcd", "bytes 100-103/1000")
    with patch("urllib.request.urlopen", return_value=response) as request:
        load = range_loader("https://example.invalid/kernel.bsp", 1000, tmp_path)
        assert load(part()) == b"abcd"
        assert load(part()) == b"abcd"
        assert request.call_count == 1
        assert request.call_args.args[0].get_header("Range") == "bytes=100-103"
    cached = next(tmp_path.iterdir())
    cached.write_bytes(b"bad!")
    with patch(
        "urllib.request.urlopen", return_value=Response(b"abcd", "bytes 100-103/1000")
    ) as request:
        assert load(part()) == b"abcd"
        assert request.call_count == 1, "changed cached data must be downloaded and verified"


@pytest.mark.parametrize(
    "failure", ["status", "range", "total", "short", "long", "hash", "encoding", "redirect"]
)
def test_failed_range_never_cached(tmp_path: Path, failure: str) -> None:
    response = Response(b"abcd", "bytes 100-103/1000")
    if failure == "status":
        response.status = 200
    if failure == "range":
        response.headers["Content-Range"] = "bytes 0-3/1000"
    if failure == "total":
        response.headers["Content-Range"] = "bytes 100-103/999"
    if failure == "short":
        response = Response(b"abc", "bytes 100-103/1000")
    if failure == "long":
        response = Response(b"abcde", "bytes 100-103/1000")
    if failure == "hash":
        response = Response(b"abce", "bytes 100-103/1000")
    if failure == "encoding":
        response.headers["Content-Encoding"] = "gzip"
    if failure == "redirect":
        response.url = "http://example.invalid/kernel.bsp"
    with patch("urllib.request.urlopen", return_value=response), pytest.raises(SpkError):
        range_loader("https://example.invalid/kernel.bsp", 1000, tmp_path)(part())
    assert not list(tmp_path.iterdir()), "failure must not leave accepted cache entries"


@pytest.mark.parametrize(
    "url", ["http://example.invalid/a", "https://user:secret@example.invalid/a", "file:///a"]
)
def test_invalid_url_rejected_before_network(tmp_path: Path, url: str) -> None:
    with patch("urllib.request.urlopen") as request:
        with pytest.raises(SpkError):
            range_loader(url, 1000, tmp_path)(part())
        request.assert_not_called()


def test_fetch_locked_subset_and_reject_changed_recipe(tmp_path: Path) -> None:
    import json

    from cartes.fetch import fetch_archives
    from cartes.locks import Archive
    from tests.test_spk_subset import recipe

    plan, parent = recipe(tmp_path)
    trees = tmp_path / "trees"
    location = trees / "skychart/data/recipe.json"
    location.parent.mkdir(parents=True)
    location.write_text(json.dumps(plan))
    digest = hashlib.sha256(location.read_bytes()).hexdigest()
    archive = Archive(
        "kernel",
        plan["source_url"],
        "441",
        plan["sha256"],
        "skychart/tools/data/spice_eph/default-de441.bsp",
        "spk-subset",
        "skychart/data/recipe.json",
        digest,
    )

    def urlopen(request: Any, **kwargs: Any) -> Response:
        first, last = map(int, request.get_header("Range")[6:].split("-"))
        response = Response(parent[first : last + 1], f"bytes {first}-{last}/{len(parent)}")
        return response

    with patch("urllib.request.urlopen", side_effect=urlopen):
        assert fetch_archives((archive,), tmp_path / "cache", trees) == {"kernel": plan["sha256"]}
    target = trees / archive.extract_to
    assert hashlib.sha256(target.read_bytes()).hexdigest() == plan["sha256"]
    location.write_text("{}")
    with pytest.raises(Exception, match="recipe hash"):
        fetch_archives((archive,), tmp_path / "cache", trees)


@pytest.mark.parametrize(
    "field,value",
    [
        ("extract_to", "../outside.bsp"),
        ("recipe", "../recipe.json"),
        ("extract_to", "/absolute.bsp"),
    ],
)
def test_subset_path_cannot_escape_source_tree(tmp_path: Path, field: str, value: str) -> None:
    from dataclasses import replace

    from cartes.fetch import fetch_archives
    from cartes.locks import Archive

    archive = Archive(
        "kernel",
        "https://example.invalid/kernel.bsp",
        "441",
        "0" * 64,
        "skychart/default.bsp",
        "spk-subset",
        "skychart/recipe.json",
        "0" * 64,
    )
    with pytest.raises(Exception, match="source tree"):
        fetch_archives(
            (replace(archive, **{field: value}),), tmp_path / "cache", tmp_path / "trees"
        )
