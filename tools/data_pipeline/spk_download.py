# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Strict HTTPS ranges for pinned scientific SPK subset recipes."""

from __future__ import annotations

import hashlib
import urllib.request
from collections.abc import Callable
from pathlib import Path
from typing import Any

from .source_identity import product_user_agent
from .spk_subset import SpkError, _part_spec, _url


def range_loader(url: str, total: int, cache: Path) -> Callable[[dict[str, Any]], bytes]:
    """Verify selected ranges, never claim a full parent hash from partial data."""
    _url(url)
    if not isinstance(total, int) or isinstance(total, bool) or total <= 0:
        raise SpkError("positive parent size required")
    cache.mkdir(parents=True, exist_ok=True)

    def load(part: dict[str, Any]) -> bytes:
        spec = _part_spec(part, total)
        digest, size = str(spec["sha256"]), int(spec["size"])
        cached = cache / digest
        if cached.is_file() and not cached.is_symlink() and cached.stat().st_size == size:
            data = cached.read_bytes()
            if hashlib.sha256(data).hexdigest() == digest:
                return data
        first, last = spec["offset"], spec["offset"] + size - 1
        req = urllib.request.Request(
            url,
            headers={
                "Range": f"bytes={first}-{last}",
                "Accept-Encoding": "identity",
                "User-Agent": product_user_agent(),
            },
        )
        with urllib.request.urlopen(req, timeout=120) as response:
            _url(response.geturl())
            if (
                response.status != 206
                or response.headers.get("Content-Range") != f"bytes {first}-{last}/{total}"
            ):
                raise SpkError("server did not return the exact pinned range")
            if response.headers.get("Content-Encoding", "identity") != "identity":
                raise SpkError("encoded range response is not accepted")
            data = bytes(response.read(size + 1))
        if len(data) != size or hashlib.sha256(data).hexdigest() != digest:
            raise SpkError("scientific data range size/hash mismatch")
        # Only verified bytes enter the cache. Atomic replacement does not follow symlinks.
        temporary = cache / (digest + ".partial")
        if temporary.is_symlink():
            raise SpkError("cache temporary path is a symlink")
        temporary.write_bytes(data)
        temporary.replace(cached)
        return data

    return load
