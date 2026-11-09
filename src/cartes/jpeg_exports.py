"""Preserve JPEG's GNU export-control input without a linker-map suffix."""

from __future__ import annotations

import hashlib
import inspect
from pathlib import Path


def prepare(directory: Path) -> None:
    source = directory / "libjpeg.map"
    target = directory / "libjpeg.exports"
    expected = "c122e170291e47c668da73b12467755a629777605cb6e8f9771b8ed19dcfd2f3"
    if source.is_symlink() or not source.is_file() or target.exists():
        raise ValueError("missing or ambiguous JPEG export-control input")
    if hashlib.sha256(source.read_bytes()).hexdigest() != expected:
        raise ValueError("JPEG export-control input differs from the pinned9f release")
    edits: list[tuple[Path, str]] = []
    for name in ("Makefile.am", "Makefile.in"):
        path = directory / name
        if path.is_symlink():
            raise ValueError("unsafe JPEG makefile")
        text = path.read_text()
        if text.count("libjpeg.map") != 2 or "libjpeg.exports" in text:
            raise ValueError("unexpected JPEG export-control recipe")
        edits.append((path, text.replace("libjpeg.map", "libjpeg.exports")))
    source.rename(target)
    for path, text in edits:
        path.write_text(text)


def guest_script() -> str:
    return (
        "import hashlib,sys\nfrom pathlib import Path\n"
        + inspect.getsource(prepare)
        + "\nprepare(Path(sys.argv[1]))\n"
    )
