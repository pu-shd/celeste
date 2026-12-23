"""Native optional catalog proof; original NC data never leaves the guest."""

from __future__ import annotations

import configparser
import math
import re
from pathlib import Path
from typing import TYPE_CHECKING, Any

from cartes import config
from cartes.errors import IntegrityError

if TYPE_CHECKING:
    from cartes.branding import Identity
    from cartes.build import BuildPaths
    from cartes.executor import Executor
    from cartes.runner import Runner
    from cartes.vm import Golden, Guest, VMHost

DRIVER_RELATIVE = "native-tests/optional-stars/optional-original-driver"
SUMMARY_END = (
    "PASS: actual decline and accept, pinned private conversion, "
    "conditional credits, original bytes preserved"
)


def parse_original_summary(text: str) -> dict[str, Any]:
    lines = text.splitlines()
    if (
        len(lines) != 3
        or lines[0]
        != (
            "PASS: original optional observations=117955 "
            "negative_parallax=4196 measured_zero_motion=67"
        )
        or lines[2] != SUMMARY_END
    ):
        raise IntegrityError("missing or unparsed original optional catalog evidence")
    match = re.fullmatch(
        r"MAX position_deg=([0-9.]+) magnitude=([0-9.]+) "
        r"motion_arcsec_year=([0-9.]+) parallax_arcsec=([0-9.]+)",
        lines[1],
    )
    if match is None:
        raise IntegrityError("unparsed optional catalog numeric evidence")
    try:
        values = [float(value) for value in match.groups()]
    except ValueError as error:
        raise IntegrityError("invalid optional catalog number") from error
    limits = [0.5 / 3600000 + 5.1e-10, 0.00101, 1e-6, 1e-6]
    if any(
        not math.isfinite(value) or not 0 <= value <= bound
        for value, bound in zip(values, limits, strict=True)
    ):
        raise IntegrityError("original optional catalog exceeds recorded format bounds")
    return {
        "result": "pass",
        "records": 117955,
        "negative_parallaxes": 4196,
        "measured_zero_motions": 67,
        "epoch": 1991.25,
        "band": "V",
        "max_position_error_deg": values[0],
        "max_magnitude_error": values[1],
        "max_motion_error_arcsec_year": values[2],
        "max_parallax_error_arcsec": values[3],
    }


def compare_optional_configs(
    before: str,
    after: str,
    catalog: str,
    profiles: tuple[str, str],
    private_configurations: tuple[str, str] | None = None,
) -> dict[str, Any]:
    settings = []
    try:
        for index, (text, prefix) in enumerate(zip((before, after), profiles, strict=True)):
            if not text or len(text) > 2000000:
                raise ValueError("missing saved optional chart settings")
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
                    raise ValueError("uncontrolled optional chart setting: " + key)
            cats = parser["catalog"]
            primary = cats.get("starcatpath1")
            if private_configurations is not None:
                retained = private_configurations[index]
                if not retained or len(retained) > 2000000:
                    raise ValueError("missing retained private catalog configuration")
                private = configparser.ConfigParser(interpolation=None)
                private.read_string(retained)
                retained_primary = private["catalog"].get("starcatpath1")
                if retained_primary != catalog or (
                    primary is not None and primary != retained_primary
                ):
                    raise ValueError("retained private catalog selection differs")
                primary = retained_primary
            if cats.get("gcatnum") != "0" or primary != catalog or cats.get("starcaton1") != "1":
                raise ValueError("optional catalog is not the sole primary")
            for key, value in cats.items():
                if re.fullmatch(r"starcaton[0-9]+", key) and value == "1" and key != "starcaton1":
                    raise ValueError("duplicate or unrelated optional star catalog")
            settings.append(values)
        if (
            settings[0].get(("default_chart", "showstars")) != "0"
            or settings[1].get(("default_chart", "showstars")) != "1"
        ):
            raise ValueError("optional star visibility was not toggled")
        settings[0][("default_chart", "showstars")] = "1"
        if settings[0] != settings[1]:
            raise ValueError("optional chart settings changed beyond star visibility")
    except (ValueError, KeyError, configparser.Error) as error:
        raise IntegrityError("invalid optional star-render settings: " + str(error)) from error
    return {
        "result": "pass",
        "active_supplements": [],
        "only_setting_changed": "default_chart.ShowStars",
    }


def render_optional_in_guest(
    runner: Runner,
    guest: Guest,
    distribution: Path,
    identity: Identity,
    private_catalog: Path,
    local: Path,
) -> dict[str, Any]:
    from cartes.fsutil import atomic_write_json
    from cartes.star_catalog_render import compare_bitmaps

    local.mkdir(parents=True, exist_ok=True)
    remote_root = distribution.parent / "optional-stellar-render"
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
            "starcatpath1=" + str(private_catalog),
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
        for filename, suffix in (
            ("chart.bmp", ".bmp"),
            ("chart.cdc3", ".cdc3"),
            ("config.ini", "-retained.ini"),
        ):
            guest.get(runner, folder / filename, local / (label + suffix))
    settings = compare_optional_configs(
        (local / "stars-off.cdc3").read_text(),
        (local / "stars-on.cdc3").read_text(),
        str(private_catalog),
        (profiles[0], profiles[1]),
        (
            (local / "stars-off-retained.ini").read_text(),
            (local / "stars-on-retained.ini").read_text(),
        ),
    )
    pixels = compare_bitmaps(
        (local / "stars-off.bmp").read_bytes(), (local / "stars-on.bmp").read_bytes()
    )
    result = {**pixels, "settings": settings, "catalog": "private-original-hipparcos"}
    atomic_write_json(local / "report.json", result)
    return result


def validate_driver(path: Path) -> Path:
    from cartes import profile_native

    try:
        return profile_native.validate_driver(path)
    except IntegrityError as error:
        raise IntegrityError("invalid native optional catalog driver") from error


def collect(runner: Runner, guest: Executor, paths: BuildPaths) -> None:
    source = paths.src / "build/optional-stars/MacOS/optional-original-vectors"
    runner.run(guest.command(["/bin/test", "-f", str(source)]))
    architectures = runner.run(guest.command(["/usr/bin/lipo", "-archs", str(source)])).stdout
    if architectures.split() != ["arm64"]:
        raise IntegrityError("optional catalog driver lacks exact arm64 architecture evidence")
    destination = paths.prefix.parent / DRIVER_RELATIVE
    runner.run(guest.command(["/bin/mkdir", "-p", str(destination.parent)]))
    runner.run(guest.command(["/bin/cp", str(source), str(destination)]))
    runner.run(guest.command(["/bin/chmod", "0555", str(destination)]))


def run_original_summary(runner: Runner, argv: list[str], local: Path) -> dict[str, Any]:
    from uuid import uuid4

    output = local / "original-vectors.txt"
    if output.exists():
        output.rename(local / f"original-vectors.{uuid4().hex}.previous.txt")
    result = runner.run(argv, timeout=900, stdout_path=output)
    if result.returncode:
        raise IntegrityError("optional original-source native flow failed")
    return parse_original_summary(output.read_text())


def candidate_check(
    host: VMHost,
    golden: Golden,
    version: str,
    candidate: Path,
    identity: Identity,
    driver: Path,
    local: Path,
) -> Any:
    import json
    import tempfile

    from cartes import boundary, vm
    from cartes.boundary import Check
    from cartes.executor import sha256
    from cartes.fsutil import atomic_write_json, sha256_file

    validate_driver(driver)
    local.mkdir(parents=True, exist_ok=True)
    main, converter = identity.applications[0], identity.applications[2]
    with tempfile.TemporaryDirectory() as temporary:
        archive = Path(temporary) / "candidate.tar"
        vm._tar_tree(candidate, archive, "candidate")
        with vm.build_clone(host, golden, version + "-optional-stars", graphics=True) as (
            guest,
            argv,
        ):
            boundary.require_pass(vm.guest_checks(host.runner, guest, argv, None))
            runner = host.runner
            remote_root = vm.GUEST_TEST / "optional-proof"
            remote = remote_root / "candidate.tar"
            runner.run(guest.command(["/bin/mkdir", "-p", str(remote_root / "MacOS")]))
            guest.put(runner, archive, remote)
            if sha256(runner, guest, remote) != sha256_file(archive):
                raise IntegrityError("optional candidate changed during guest transfer")
            runner.run(guest.command(["/usr/bin/tar", "-xf", str(remote), "-C", str(remote_root)]))
            distribution = remote_root / "candidate"
            runner.run(
                guest.command(
                    [
                        "/bin/cp",
                        "-R",
                        str(distribution / main.bundle_name / "Contents/Frameworks"),
                        str(remote_root / "Frameworks"),
                    ]
                )
            )
            remote_driver = remote_root / "MacOS/optional-original-driver"
            guest.put(runner, driver, remote_driver)
            if sha256(runner, guest, remote_driver) != sha256_file(driver):
                raise IntegrityError("optional native driver changed during guest transfer")
            runner.run(guest.command(["/bin/chmod", "0555", str(remote_driver)]))
            private = remote_root / "accepted private catalog"
            original = run_original_summary(
                runner,
                guest.command(
                    [
                        str(remote_driver),
                        str(private),
                        str(
                            distribution
                            / converter.bundle_name
                            / "Contents/MacOS"
                            / converter.executable
                        ),
                    ]
                ),
                local,
            )
            render = render_optional_in_guest(
                runner,
                guest,
                distribution,
                identity,
                private / "optional-hipparcos-v1/catalog",
                local / "render",
            )
    proof = {
        "result": "pass",
        "original": original,
        "render": render,
        "driver_sha256": sha256_file(driver),
        "original_data_exported": False,
    }
    atomic_write_json(local / "report.json", proof)
    return Check("catalog.optional_original", "pass", json.dumps(proof, sort_keys=True))


def require_report_check(document: dict[str, Any]) -> None:
    checks = document.get("checks")
    if not isinstance(checks, list):
        raise IntegrityError("missing native optional catalog checks")
    matches = [
        row
        for row in checks
        if isinstance(row, dict) and row.get("name") == "catalog.optional_original"
    ]
    if (
        len(matches) != 1
        or matches[0].get("kind") != "automated"
        or matches[0].get("result") != "pass"
    ):
        raise IntegrityError(
            "required native optional catalog check is missing, duplicated or unsuccessful"
        )
