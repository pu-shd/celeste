"""Automated stellar rendering checks; native executables run only in the guest."""

from __future__ import annotations

import hashlib
import struct
from pathlib import Path
from typing import TYPE_CHECKING, Any

if TYPE_CHECKING:
    from cartes.branding import Identity
    from cartes.runner import Runner
    from cartes.vm import Golden, Guest, VMHost

from cartes import config
from cartes.boundary import Check
from cartes.errors import IntegrityError


def _pixels(data: bytes) -> list[bytes]:
    if len(data) < 54 or len(data) > 2000000 or data[:2] != b"BM":
        raise IntegrityError("missing or invalid star-render bitmap")
    size, offset = struct.unpack_from("<I", data, 2)[0], struct.unpack_from("<I", data, 10)[0]
    dib, width, height, planes, bits, compression = struct.unpack_from("<IiiHHI", data, 14)
    if (
        size != len(data)
        or dib < 40
        or offset < 14 + dib
        or width != 640
        or abs(height) != 480
        or planes != 1
        or bits not in (24, 32)
        or compression not in (0, 3)
    ):
        raise IntegrityError("unexpected star-render bitmap dimensions or format")
    stride = ((width * bits + 31) // 32) * 4
    if offset + stride * abs(height) != len(data):
        raise IntegrityError("truncated or extra star-render bitmap pixels")
    pixels = []
    for y in range(abs(height)):
        source_y = abs(height) - 1 - y if height > 0 else y
        for x in range(width):
            start = offset + source_y * stride + x * (bits // 8)
            pixels.append(data[start : start + 3])
    return pixels


def compare_bitmaps(before: bytes, after: bytes) -> dict[str, Any]:
    off, on = _pixels(before), _pixels(after)
    changed = [i for i, (a, b) in enumerate(zip(off, on, strict=True)) if a != b]
    beyond_legend = sum(i % 640 >= 160 or i // 640 >= 128 for i in changed)
    if (
        not 1000 <= len(changed) <= 640 * 480 // 2
        or beyond_legend < 1000
        or len(set(on)) <= len(set(off))
    ):
        raise IntegrityError(
            "star render is blank, unchanged, or differs only in its legend/background"
        )
    return {
        "result": "pass",
        "width": 640,
        "height": 480,
        "changed_pixels": len(changed),
        "changed_pixels_outside_legend": beyond_legend,
        "off_colours": len(set(off)),
        "on_colours": len(set(on)),
        "off_sha256": hashlib.sha256(before).hexdigest(),
        "on_sha256": hashlib.sha256(after).hexdigest(),
    }


def compare_saved_configs(
    before: str, after: str, distribution: str, profiles: tuple[str, str]
) -> dict[str, Any]:
    import configparser
    import re

    settings = []
    try:
        for text, prefix in zip((before, after), profiles, strict=True):
            if not text or len(text) > 2000000:
                raise ValueError("missing saved chart settings")
            parser = configparser.ConfigParser(interpolation=None)
            parser.read_string(text)
            values = {
                (section, key): value.replace(prefix, "PROFILE")
                for section in parser.sections()
                for key, value in parser[section].items()
            }
            for key, expected in {
                "projpole": "0",
                "horizonopaque": "0",
                "showplanet": "0",
                "shownebulae": "0",
            }.items():
                if values.get(("default_chart", key)) != expected:
                    raise ValueError("uncontrolled chart setting: " + key)
            catalog = parser["catalog"]
            if (
                catalog.get("gcatnum") != "1"
                or catalog.get("catname0") != "Brgt"
                or catalog.get("catactif0") != "1"
                or catalog.get("catpath0") != distribution + "/cat/bright-stars"
            ):
                raise ValueError("render does not use only the owned bright supplement")
            for key, value in catalog.items():
                if (
                    re.fullmatch(r"starcaton[0-9]+", key)
                    and value == "1"
                    and key not in {"starcaton1", "starcaton14"}
                ):
                    raise ValueError("unrelated star catalog active during render")
            settings.append(values)
        if (
            settings[0].get(("default_chart", "showstars")) != "0"
            or settings[1].get(("default_chart", "showstars")) != "1"
        ):
            raise ValueError("star visibility was not explicitly toggled")
        settings[0][("default_chart", "showstars")] = "1"
        if settings[0] != settings[1]:
            raise ValueError("saved chart settings changed beyond star visibility")
    except (ValueError, KeyError, configparser.Error) as error:
        raise IntegrityError("invalid native star-render settings: " + str(error)) from error
    return {
        "result": "pass",
        "active_supplements": ["Brgt"],
        "only_setting_changed": "default_chart.ShowStars",
    }


def render_in_guest(
    runner: Runner, guest: Guest, distribution: Path, identity: Identity, local: Path
) -> dict[str, Any]:
    from cartes.fsutil import atomic_write_json

    local.mkdir(parents=True, exist_ok=True)
    remote_root = distribution.parent / "stellar-render"
    binary = (
        distribution
        / identity.applications[0].bundle_name
        / "Contents/MacOS"
        / identity.applications[0].executable
    )
    profiles = []
    for enabled in (False, True):
        label = "stars-on" if enabled else "stars-off"
        folder = remote_root / label
        profiles.append(str(folder))
        runner.run(guest.command(["/bin/mkdir", "-p", str(folder)]))
        lines = [
            "[main]",
            "version=" + config.PROFILE_CONFIG_VERSION,
            "[observatory]",
            "ObsTZ=Etc/UTC",
            "[catalog]",
            "GCatNum=0",
            "starcatpath1=" + str(distribution / "cat/gaia-default"),
        ]
        lines += [f"starcatdef{i}={int(i == 1)}" for i in range(1, 20)]
        lines += [
            "[default_chart]",
            "ProjPole=0",
            "HorizonOpaque=0",
            "FillHorizon=0",
            "ShowHorizon0=0",
            "HorizonRise=0",
            "ShowStars=" + str(int(enabled)),
        ]
        lines += [
            key + "=0"
            for key in (
                "ShowNebulae",
                "ShowPlanet",
                "ShowAsteroid",
                "ShowComet",
                "ShowConstL",
                "ShowConstB",
                "ShowMilkyWay",
                "ShowGrid",
                "ShowEqGrid",
                "ShowHorizon",
                "ShowLabelAll",
            )
        ]
        configuration = local / (label + "-input.ini")
        configuration.write_text("\n".join(lines) + "\n")
        guest.put(runner, configuration, folder / "config.ini")
        runner.run(
            guest.command(
                [
                    str(binary),
                    "--daemon",
                    "--nosplash",
                    "--datadir=" + str(distribution),
                    "--userdir=" + str(folder / "profile"),
                    "--config=" + str(folder / "config.ini"),
                    "--setdate=2000-01-01T00:00:00",
                    "--setfov=40",
                    "--setra=05h00m00s",
                    "--setdec=00d00m00s",
                    "--resize=640 480",
                    "--saveimg=BMP " + str(folder / "chart.bmp") + " 100",
                    "--savecdc3=" + str(folder / "chart.cdc3"),
                    "--quit",
                ]
            ),
            timeout=180,
            stdout_path=local / (label + "-run.log"),
        )
        for filename, suffix in (("chart.bmp", ".bmp"), ("chart.cdc3", ".cdc3")):
            guest.get(runner, folder / filename, local / (label + suffix))
    settings = compare_saved_configs(
        (local / "stars-off.cdc3").read_text(),
        (local / "stars-on.cdc3").read_text(),
        str(distribution),
        (profiles[0], profiles[1]),
    )
    pixels = compare_bitmaps(
        (local / "stars-off.bmp").read_bytes(), (local / "stars-on.bmp").read_bytes()
    )
    result = {**pixels, "settings": settings, "catalog": "gaia-default+bright-stars"}
    atomic_write_json(local / "report.json", result)
    return result


def candidate_check(
    host: VMHost, golden: Golden, version: str, candidate: Path, identity: Identity, local: Path
) -> Check:
    import tempfile

    from cartes import boundary, vm
    from cartes.executor import sha256
    from cartes.fsutil import sha256_file

    with tempfile.TemporaryDirectory() as temporary:
        archive = Path(temporary) / "candidate.tar"
        vm._tar_tree(candidate, archive, "candidate")
        with vm.build_clone(host, golden, version + "-stellar-render", graphics=True) as (
            guest,
            argv,
        ):
            boundary.require_pass(vm.guest_checks(host.runner, guest, argv, None))
            remote = vm.GUEST_TEST / "stellar-candidate.tar"
            host.runner.run(guest.command(["/bin/mkdir", "-p", str(remote.parent)]))
            guest.put(host.runner, archive, remote)
            if sha256(host.runner, guest, remote) != sha256_file(archive):
                raise IntegrityError("candidate changed during stellar-render transfer")
            host.runner.run(
                guest.command(["/usr/bin/tar", "-xf", str(remote), "-C", str(remote.parent)])
            )
            result = render_in_guest(
                host.runner, guest, remote.parent / "candidate", identity, local
            )
    import json

    return Check("render.free_default_stars", "pass", json.dumps(result, sort_keys=True))
