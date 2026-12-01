# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_celeste_identity_retains_previous_profile_import() -> None:
    branding = (ROOT / "skychart/cu_branding.pas").read_text()
    assert "ProductName = 'Celeste';" in branding
    assert "ProductSlug = 'celeste';" in branding
    assert "ProductHomeURL = 'https://github.com/pu-shd/celeste';" in branding
    assert "PreviousProductName = 'NavCeleste';" in branding
    main = (ROOT / "skychart/pu_main.pas").read_text()
    assert "[PreviousProductName, LegacyDataDirectoryName]" in main
    assert (ROOT / "README.Celeste.md").is_file()
