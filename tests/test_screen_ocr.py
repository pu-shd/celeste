"""Host-side OCR helper for native-test screenshots."""

from __future__ import annotations

import json
from pathlib import Path

import numpy as np
import pytest

from cartes import screen_ocr
from cartes.errors import IntegrityError
from tests.fakes import FakeRunner


def test_parse_reads_lines_and_word_boxes() -> None:
    output = json.dumps(
        [
            {
                "text": "Search by name: Simbad,",
                "x": 10,
                "y": 20,
                "width": 300,
                "height": 30,
                "confidence": 1,
                "words": [{"text": "Simbad,", "x": 200, "y": 20, "width": 100, "height": 30}],
            }
        ]
    )
    (line,) = screen_ocr.parse(output)
    assert line.text == "Search by name: Simbad,"
    assert line.center == (160, 35)
    assert line.words[0].center == (250, 35)
    assert line.inside(0, 0, 400, 100) and not line.inside(0, 0, 100, 100)


@pytest.mark.parametrize("bad", ["not json", "{}", '[{"text": "x"}]', '["x"]'])
def test_parse_rejects_malformed_output(bad: str) -> None:
    with pytest.raises(IntegrityError):
        screen_ocr.parse(bad)


def test_build_compiles_once_per_source_revision(tmp_path: Path) -> None:
    def swiftc(argv: list[str]) -> tuple[int, str, str]:
        output = Path(argv[argv.index("-o") + 1])
        output.write_text("#!/bin/sh\n")
        output.chmod(0o755)
        return 0, "", ""

    runner = FakeRunner().on("/usr/bin/xcrun", "swiftc", fn=swiftc)
    first = screen_ocr.build(runner, tmp_path / "tools")
    second = screen_ocr.build(runner, tmp_path / "tools")
    assert first == second and first.name.startswith("screen-ocr-")
    assert len(runner.called("swiftc")) == 1
    assert runner.called("swiftc")[0][-1] == str(screen_ocr.SOURCE)


def test_recognizer_passes_a_png_to_the_helper(tmp_path: Path) -> None:
    seen: list[bytes] = []

    def helper(argv: list[str]) -> tuple[int, str, str]:
        seen.append(Path(argv[1]).read_bytes())
        return 0, "[]", ""

    runner = FakeRunner().on(str(tmp_path / "ocr"), fn=helper)
    reader = screen_ocr.Recognizer(runner, tmp_path / "ocr", tmp_path / "scratch/screen.png")
    assert reader.read(np.zeros((4, 4, 3), dtype=np.uint8)) == []
    assert seen[0].startswith(b"\x89PNG")


def test_swift_source_is_packaged() -> None:
    assert screen_ocr.SOURCE.is_file()
    pyproject = (Path(__file__).parents[1] / "pyproject.toml").read_text()
    assert '"screen_ocr.swift"' in pyproject
