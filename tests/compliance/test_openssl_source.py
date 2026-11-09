# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_mac_install_and_every_runtime_harness_use_the_source_built_libraries() -> None:
    assert not (ROOT / "system_integration/MacOSX/data/openssl-mac-arm64.tgz").exists()
    installer = (ROOT / "install_darwin.sh").read_text()
    assert "scripts/copy-openssl.sh" in installer
    assert "openssl-mac" not in installer
    for name in (
        "about-credit",
        "dss-vectors",
        "edit-vectors",
        "ephemeris-vectors",
        "sort-vectors",
        "sqlite-vectors",
    ):
        text = (ROOT / f"scripts/{name}.sh").read_text()
        assert "scripts/copy-openssl.sh" in text
        assert "openssl-mac" not in text
    helper = (ROOT / "scripts/copy-openssl.sh").read_text()
    assert "set -euo pipefail" in helper
    assert "NAVCELESTE_OPENSSL_LIBDIR:?" in helper
    assert "kern.hv_vmm_present" in helper
    assert "libcrypto.3.dylib" in helper and "libssl.3.dylib" in helper


def test_actual_https_probe_is_required_in_the_mac_build() -> None:
    makefile = (ROOT / "skychart/Makefile.in").read_text()
    assert "https-check" in makefile
    assert "scripts/https-vectors.sh" in makefile
    probe = (ROOT / "tests/https/vectors.pas").read_text()
    assert json.loads((ROOT / "tests/https/expected.json").read_text())["version"] == "3.5.9"
    assert "OpenSSL " in probe
    assert "https://" in probe
    assert "SHA256" in probe


def test_mac_shared_c_libraries_emit_separate_linker_maps() -> None:
    for relative in (
        "skychart/library/wcs/Makefile",
        "skychart/library/calceph/Makefile",
        "skychart/library/chealpix/Makefile.darwin64",
    ):
        flags = [
            line
            for line in (ROOT / relative).read_text().splitlines()
            if "LIBFLAGS" in line and "-mmacos-version-min=11.0" in line
        ]
        assert len(flags) == 1
        assert "-Wl,-map,$@.map" in flags[0]


def test_https_probe_uses_the_existing_synapse_unit_search_path() -> None:
    script = (ROOT / "scripts/https-vectors.sh").read_text()
    assert '"-Fu$project_root/skychart/component/synapse"' in script
    assert (ROOT / "skychart/component/synapse/httpsend.pas").is_file()
