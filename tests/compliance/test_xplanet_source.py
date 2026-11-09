# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_mac_renderer_is_copied_only_from_the_isolated_source_build() -> None:
    assert not (ROOT / "system_integration/MacOSX/data/xplanet-mac-arm64.tgz").exists()
    installer = (ROOT / "install_darwin.sh").read_text()
    assert "scripts/copy-xplanet.sh" in installer
    assert "xplanet-mac" not in installer
    helper = (ROOT / "scripts/copy-xplanet.sh").read_text()
    assert "set -euo pipefail" in helper
    assert "NAVCELESTE_XPLANET_LIBDIR:?" in helper
    assert "kern.hv_vmm_present" in helper
    assert "libjpeg.9.dylib" in helper and "libpng16.16.dylib" in helper
    assert "libz" not in helper


def test_svn_input_manifest_records_immutable_revision_and_every_input_hash() -> None:
    recipe = json.loads((ROOT / "data/native/xplanet-svn-r224.json").read_text())
    assert recipe["revision"] == 224
    assert recipe["base_url"] == "https://svn.code.sf.net/p/xplanet/code/!svn/bc/224/trunk/"
    assert len(recipe["files"]) > 200
    records = {r["path"]: r for r in recipe["files"]}
    assert len(records) == len(recipe["files"])
    assert "configure" in records and "COPYING" in records and "src/xplanet.cpp" in records
    assert all(len(r["sha256"]) == 64 and r["size"] >= 0 for r in recipe["files"])
