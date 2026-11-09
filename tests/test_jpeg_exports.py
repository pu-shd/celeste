from pathlib import Path

import pytest

from cartes.jpeg_exports import prepare


def test_preserve_gnu_export_input_under_unambiguous_name(tmp_path: Path) -> None:
    raw = b"LIBJPEG_9.0 {\n  global:\n    *;\n};\n"
    (tmp_path / "libjpeg.map").write_bytes(raw)
    for name in ("Makefile.am", "Makefile.in"):
        (tmp_path / name).write_text("OTHERFILES=libjpeg.map\n--version-script=libjpeg.map\n")
    prepare(tmp_path)
    assert not (tmp_path / "libjpeg.map").exists()
    assert (tmp_path / "libjpeg.exports").read_bytes() == raw
    for name in ("Makefile.am", "Makefile.in"):
        assert (tmp_path / name).read_text() == (
            "OTHERFILES=libjpeg.exports\n--version-script=libjpeg.exports\n"
        )


def test_invalid_export_recipe_fails_before_modifying_any_input(tmp_path: Path) -> None:
    for name in ("libjpeg.map", "Makefile.am", "Makefile.in"):
        (tmp_path / name).write_text("unknown")
    before = {p.name: p.read_bytes() for p in tmp_path.iterdir()}
    with pytest.raises(ValueError):
        prepare(tmp_path)
    assert {p.name: p.read_bytes() for p in tmp_path.iterdir()} == before
