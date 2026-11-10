# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from __future__ import annotations

import hashlib
import io
import re
from pathlib import Path
from typing import Any
from unittest.mock import patch

import pytest

from tools.data_pipeline.spk_download import range_loader
from tools.data_pipeline.spk_subset import SpkError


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
        unit = (Path(__file__).resolve().parents[2] / "skychart/cu_branding.pas").read_text()
        name = re.search(r"ProductName = '([^']+)';", unit)
        version = re.search(r"ProductVersion = '([^']+)';", unit)
        assert name is not None and version is not None
        assert request.call_args.args[0].get_header("User-agent") == name[1] + "/" + version[1]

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
