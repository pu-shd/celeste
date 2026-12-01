# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "skychart/library/wcs"


def test_original_wcs_adapter_uses_its_documented_gpl_grant() -> None:
    source = (ROOT / "cdcwcs.c").read_bytes()
    notice, original = source.split(b"/* CATOASTRO ORIGIN NOTICE END */\n", 1)
    assert b"SPDX-License-Identifier: GPL-2.0-or-later" in notice
    assert b"Patrick Chevalley" in notice and b"Smithsonian Astrophysical Observatory" in notice
    assert hashlib.sha256(original).hexdigest() == (
        "2af4d0c04fc15b1b3640b3b5bf08936a803b1b381db879a6d297791a188d2e77"
    )


def test_the_wcs_build_uses_the_adapter_without_unused_image_filters() -> None:
    assert not (ROOT / "imutil.c").exists()
    for name in ("Makefile", "Makefile.win32", "Makefile.win64"):
        target = (ROOT / name).read_text()
        assert "imutil.o" not in target
        assert "cdcwcs.o" in target
