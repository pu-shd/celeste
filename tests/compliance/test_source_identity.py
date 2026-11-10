# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

from pathlib import Path

import pytest

from tools.data_pipeline.source_identity import product_user_agent


def test_pipeline_identity_reads_the_canonical_unit(tmp_path: Path) -> None:
    unit = tmp_path / "cu_branding.pas"
    unit.write_text("  ProductName = 'ExampleSky';\n  ProductVersion = '2.3.4-rc.5';\n")
    assert product_user_agent(unit) == "ExampleSky/2.3.4-rc.5"


@pytest.mark.parametrize(
    "text",
    [
        "",
        "ProductName = 'ExampleSky';",
        "ProductName = 'ExampleSky';\nProductVersion = '';",
        "ProductName = 'ExampleSky';\nProductName = 'Other';\nProductVersion = '1.0.0';",
        "ProductName = 'Bad Name';\nProductVersion = '1.0.0';",
        "ProductName = 'ExampleSky';\nProductVersion = 'bad/version';",
    ],
)
def test_missing_ambiguous_or_unsafe_identity_fails_closed(tmp_path: Path, text: str) -> None:
    unit = tmp_path / "cu_branding.pas"
    unit.write_text(text)
    with pytest.raises(ValueError):
        product_user_agent(unit)


def test_missing_linked_or_oversized_identity_is_rejected(tmp_path: Path) -> None:
    with pytest.raises(ValueError):
        product_user_agent(tmp_path / "missing.pas")
    unit = tmp_path / "large.pas"
    unit.write_text("x" * 65537)
    with pytest.raises(ValueError):
        product_user_agent(unit)
    linked = tmp_path / "linked.pas"
    linked.symlink_to(unit)
    with pytest.raises(ValueError):
        product_user_agent(linked)
