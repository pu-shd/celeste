from __future__ import annotations

import struct
from pathlib import Path
from typing import cast

import pytest

from cartes import config
from cartes.errors import IntegrityError
from cartes.star_catalog_render import compare_bitmaps


def bitmap(stars: bool, *, width: int = 640) -> bytes:
    height = 480
    stride = ((width * 24 + 31) // 32) * 4
    pixels = bytearray(stride * height)
    if stars:
        for y in range(100, 300, 2):
            for x in range(200, min(width, 400), 2):
                start = y * stride + x * 3
                pixels[start : start + 3] = b"\xff\xff\xff"
    header = b"BM" + struct.pack("<IHHI", 54 + len(pixels), 0, 0, 54)
    header += struct.pack("<IiiHHIIiiII", 40, width, height, 1, 24, 0, len(pixels), 0, 0, 0, 0)
    return header + pixels


def test_render_comparison_requires_actual_star_pixels_beyond_the_legend() -> None:
    result = compare_bitmaps(bitmap(False), bitmap(True))
    assert result["result"] == "pass" and result["changed_pixels"] == 10000
    assert result["width"] == 640 and result["height"] == 480


@pytest.mark.parametrize(
    "mutation",
    ["identical", "empty", "truncated", "size", "all_pixels", "legend_only", "wrong_magic"],
)
def test_blank_or_unparsed_render_cannot_pass(mutation: str) -> None:
    before, after = bitmap(False), bitmap(True)
    if mutation == "identical":
        after = before
    elif mutation == "empty":
        after = b""
    elif mutation == "truncated":
        after = after[:-1]
    elif mutation == "size":
        after = bitmap(True, width=800)
    elif mutation == "all_pixels":
        after = after[:54] + b"\xff" * (len(after) - 54)
    elif mutation == "legend_only":
        raw = bytearray(before)
        # Positive-height BMP is bottom-up; draw only the top-left legend rectangle.
        for y in range(400, 480):
            raw[54 + y * 1920 : 54 + y * 1920 + 300] = b"\xff" * 300
        after = bytes(raw)
    else:
        after = b"ZZ" + after[2:]
    with pytest.raises(IntegrityError):
        compare_bitmaps(before, after)


def saved(stars: bool) -> str:
    return (
        "[default_chart]\nShowStars="
        + str(int(stars))
        + "\nProjPole=0\nHorizonOpaque=0\nShowPlanet=0\nShowNebulae=0\n[catalog]\n"
        "GCatNum=1\nCatName0=Brgt\nCatPath0=/guest/candidate/cat/bright-stars\n"
        "CatActif0=1\nstarcaton1=1\nstarcaton2=0\n"
    )


def test_saved_application_configs_prove_only_star_visibility_changed() -> None:
    from cartes.star_catalog_render import compare_saved_configs

    result = compare_saved_configs(
        saved(False), saved(True), "/guest/candidate", ("/guest/off", "/guest/on")
    )
    assert result["result"] == "pass" and result["active_supplements"] == ["Brgt"]


@pytest.mark.parametrize(
    "mutation",
    [
        "missing",
        "same",
        "other_change",
        "other_catalog",
        "supplement_disabled",
        "wrong_path",
        "empty",
    ],
)
def test_render_config_gate_rejects_missing_or_uncontrolled_settings(mutation: str) -> None:
    from cartes.star_catalog_render import compare_saved_configs

    before, after = saved(False), saved(True)
    if mutation == "missing":
        after = after.replace("ShowStars=1\n", "")
    elif mutation == "same":
        after = before
    elif mutation == "other_change":
        after = after.replace("ProjPole=0", "ProjPole=1")
    elif mutation == "other_catalog":
        before = before.replace("starcaton2=0", "starcaton2=1")
        after = after.replace("starcaton2=0", "starcaton2=1")
    elif mutation == "supplement_disabled":
        before = before.replace("CatActif0=1", "CatActif0=0")
        after = after.replace("CatActif0=1", "CatActif0=0")
    elif mutation == "wrong_path":
        before = before.replace("cat/bright-stars", "cat/other")
        after = after.replace("cat/bright-stars", "cat/other")
    else:
        before = ""
    with pytest.raises(IntegrityError):
        compare_saved_configs(before, after, "/guest/candidate", ("/guest/off", "/guest/on"))


def test_native_render_commands_and_downloaded_outputs_stay_in_the_guest(tmp_path: Path) -> None:
    from cartes import branding
    from cartes.star_catalog_render import render_in_guest
    from cartes.vm import Guest
    from tests.branding_fixtures import write_source
    from tests.fakes import FakeRunner

    class FixtureGuest:
        def __init__(self) -> None:
            self.configurations: list[str] = []

        def command(self, args: list[str]) -> list[str]:
            return ["GUEST", *args]

        def put(self, runner: FakeRunner, local: Path, remote: Path) -> None:
            import configparser

            settings = configparser.ConfigParser()
            settings.read_string(local.read_text())
            assert settings["main"].get("version") == config.PROFILE_CONFIG_VERSION
            assert settings["observatory"].get("obstz") == "Etc/UTC"
            self.configurations.append(local.read_text())
            assert str(remote).startswith("/guest/stellar-render/")

        def get(self, runner: FakeRunner, remote: Path, local: Path) -> None:
            enabled = "/stars-on/" in str(remote)
            if remote.suffix == ".bmp":
                local.write_bytes(bitmap(enabled))
            else:
                local.write_text(saved(enabled))

    identity = branding.load(write_source(tmp_path / "source"))
    guest = FixtureGuest()
    runner = FakeRunner().on("GUEST", fn=lambda args: (0, "", ""))
    result = render_in_guest(
        runner, cast(Guest, guest), Path("/guest/candidate"), identity, tmp_path / "output"
    )
    assert result["changed_pixels"] == 10000 and len(guest.configurations) == 2
    assert all(args[0] == "GUEST" for args in runner.calls)
    launches = [args for args in runner.calls if "--daemon" in args]
    assert len(launches) == 2
    assert all(identity.applications[0].executable in args[1] for args in launches)
    assert all("--datadir=/guest/candidate" in args for args in launches)
    assert (tmp_path / "output/report.json").is_file()
