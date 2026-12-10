"""Read text on native-test VM screenshots with the host's Vision framework.

The Swift helper in screen_ocr.swift is compiled once per source revision into the
operator's VM tools directory with the Command Line Tools' swiftc; it never runs in the
guest. Recognized text lets the automated checks find dialogs, buttons and menu items
by their labels instead of by fixed coordinates.
"""

from __future__ import annotations

import hashlib
import json
import os
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from cartes.errors import IntegrityError
from cartes.imaging import Image, encode_png
from cartes.runner import Runner

SOURCE = Path(__file__).with_name("screen_ocr.swift")


@dataclass(frozen=True)
class TextBox:
    """Recognized text and its box in screenshot pixels (top-left origin)."""

    text: str
    x: int
    y: int
    width: int
    height: int
    words: tuple[TextBox, ...] = ()

    @property
    def center(self) -> tuple[int, int]:
        return self.x + self.width // 2, self.y + self.height // 2

    def inside(self, left: int, top: int, right: int, bottom: int) -> bool:
        cx, cy = self.center
        return left <= cx <= right and top <= cy <= bottom


def _box(item: Any) -> TextBox:
    if not isinstance(item, dict):
        raise IntegrityError("OCR helper returned a malformed record")
    try:
        text = str(item["text"])
        x, y, w, h = (int(item[k]) for k in ("x", "y", "width", "height"))
    except (KeyError, TypeError, ValueError) as error:
        raise IntegrityError("OCR helper returned a malformed record") from error
    words = tuple(_box(word) for word in item.get("words", ()))
    return TextBox(text, x, y, w, h, words)


def parse(output: str) -> list[TextBox]:
    try:
        rows = json.loads(output)
    except json.JSONDecodeError as error:
        raise IntegrityError("OCR helper did not return JSON") from error
    if not isinstance(rows, list):
        raise IntegrityError("OCR helper did not return a list")
    return [_box(row) for row in rows]


def build(runner: Runner, tools: Path) -> Path:
    """Compile the helper into `tools` unless this source revision is already built."""
    digest = hashlib.sha256(SOURCE.read_bytes()).hexdigest()[:16]
    binary = tools / f"screen-ocr-{digest}"
    if binary.is_file() and os.access(binary, os.X_OK):
        return binary
    tools.mkdir(parents=True, exist_ok=True)
    partial = binary.with_name(binary.name + ".partial")
    partial.unlink(missing_ok=True)
    runner.run(["/usr/bin/xcrun", "swiftc", "-O", "-o", str(partial), str(SOURCE)], timeout=900)
    partial.replace(binary)
    return binary


class Recognizer:
    """Runs the compiled helper on screenshots written to a private scratch file."""

    def __init__(self, runner: Runner, binary: Path, scratch: Path) -> None:
        self.runner = runner
        self.binary = binary
        self.scratch = scratch

    def read(self, image: Image) -> list[TextBox]:
        self.scratch.parent.mkdir(parents=True, exist_ok=True)
        self.scratch.write_bytes(encode_png(image, level=1))
        result = self.runner.run([str(self.binary), str(self.scratch)], timeout=120)
        return parse(result.stdout)
