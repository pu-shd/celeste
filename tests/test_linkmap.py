"""Fail-closed structural checks for Apple ld link maps."""

from pathlib import Path

import pytest

from cartes import linkmap


def map_text(objects: str = "[  1] /tmp/cu_planet.o", symbol: str = "_CU_PLANET_$$_TEST") -> str:
    return (
        "# Path: /tmp/skychart\n# Arch: arm64\n# Object files:\n"
        + objects
        + "\n# Sections:\n# Address Size Segment Section\n"
        "0x100000000 0x10 __TEXT __text\n# Symbols:\n# Address Size File Name\n"
        "0x100000000 0x10 [  1] " + symbol + "\n"
    )


def test_clean_map_has_structural_evidence(tmp_path: Path) -> None:
    path = tmp_path / "skychart.map"
    path.write_text(map_text())
    result = linkmap.inspect(path)
    assert result["result"] == "pass"
    assert result["architecture"] == "arm64"
    assert result["objects"] == 1
    assert result["symbols"] == 1


@pytest.mark.parametrize(
    "unit",
    [
        "IpHtml",
        "IpMsg",
        "IpUtils",
        "IpFileBroker",
        "LibXmlParser",
        "LibXmlComps",
        "mwFixedRecSort",
        "mwCompFrom",
        "mrecsort",
        "enhedits",
        "enhedit",
        "libmysql",
        "pasmysql",
        "u_grappavar",
    ],
)
def test_forbidden_objects_fail_case_insensitively(tmp_path: Path, unit: str) -> None:
    path = tmp_path / "skychart.map"
    path.write_text(map_text(f"[  1] /tmp/{unit.swapcase()}.o"))
    result = linkmap.inspect(path)
    assert result["result"] == "fail"
    assert result["forbidden"]


@pytest.mark.parametrize(
    "symbol", ["_IPHTML_$$_TEST", "_TIPHTMLPANEL", "_SOFA_C2S", "_U_GRAPPAVAR_$$_READ"]
)
def test_forbidden_symbols_fail(tmp_path: Path, symbol: str) -> None:
    path = tmp_path / "skychart.map"
    path.write_text(map_text(symbol=symbol))
    assert linkmap.inspect(path)["result"] == "fail"


@pytest.mark.parametrize(
    "contents", ["", "nothing", "# Arch: arm64\n", map_text().replace("arm64", "unknown")]
)
def test_unparsed_or_wrong_architecture_fails(tmp_path: Path, contents: str) -> None:
    path = tmp_path / "skychart.map"
    path.write_text(contents)
    result = linkmap.inspect(path)
    assert result["result"] == "fail"
    assert result["errors"]


def test_no_maps_is_a_failure(tmp_path: Path) -> None:
    bundle = tmp_path / "bundle"
    bundle.mkdir()
    report = linkmap.check(tmp_path / "maps", bundle)
    assert report["result"] == "fail"
    assert report["errors"]


@pytest.mark.parametrize("name", ["libgetdss.dylib", "libplan404.dylib"])
def test_dynamically_loaded_forbidden_libraries_fail(tmp_path: Path, name: str) -> None:
    maps, bundle = tmp_path / "maps", tmp_path / "bundle"
    maps.mkdir()
    bundle.mkdir()
    (maps / "skychart.map").write_text(map_text())
    (bundle / name).write_bytes(b"forbidden dynamic library")
    report = linkmap.check(maps, bundle, required=("skychart.map",))
    assert report["result"] == "fail"
    assert name in report["forbidden_files"]


def test_required_map_cannot_be_missing(tmp_path: Path) -> None:
    maps, bundle = tmp_path / "maps", tmp_path / "bundle"
    maps.mkdir()
    bundle.mkdir()
    (maps / "skychart.map").write_text(map_text())
    report = linkmap.check(maps, bundle, required=("skychart.map", "varobs.map"))
    assert report["result"] == "fail"
    assert any("varobs.map" in e for e in report["errors"])


def test_nonforbidden_substrings_do_not_trigger(tmp_path: Path) -> None:
    path = tmp_path / "skychart.map"
    path.write_text(map_text("[  1] /tmp/mylibmysqlcompat.o"))
    assert linkmap.inspect(path)["result"] == "pass"


def test_complete_clean_map_set_passes(tmp_path: Path) -> None:
    maps, bundle = tmp_path / "maps", tmp_path / "bundle"
    maps.mkdir()
    bundle.mkdir()
    for name in linkmap.REQUIRED:
        (maps / name).write_text(map_text())
    report = linkmap.check(maps, bundle)
    assert report["result"] == "pass"
    assert len(report["maps"]) == len(linkmap.REQUIRED)
    assert report["errors"] == []
