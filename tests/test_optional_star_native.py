from __future__ import annotations

from pathlib import Path

import pytest

from cartes.config import PROFILE_CONFIG_VERSION
from cartes.errors import IntegrityError
from cartes.optional_star_native import compare_optional_configs, parse_original_summary

VALID = (
    "PASS: original optional observations=117955 negative_parallax=4196 measured_zero_motion=67\n"
    "MAX position_deg=0.000000138889 magnitude=0.000000000 "
    "motion_arcsec_year=0.000000234070 parallax_arcsec=0.000000027542\n"
    "PASS: actual decline and accept, pinned private conversion, "
    "conditional credits, original bytes preserved\n"
)


def test_full_original_summary() -> None:
    assert parse_original_summary(VALID)["records"] == 117955


@pytest.mark.parametrize(
    "text",
    [
        "",
        "PASS",
        VALID + "unexpected\n",
        VALID * 2,
        VALID.replace("117955", "117954"),
        VALID.replace("4196", "0"),
        VALID.replace("0.000000138889", "0.000001"),
        VALID.replace("0.000000000", "0.01"),
        VALID.replace("0.000000234070", "nan"),
        VALID.replace("0.000000027542", "1.0"),
        VALID.replace("conditional credits", "skipped credits"),
    ],
)
def test_summary_rejects_missing_changed_or_unparsed_evidence(text: str) -> None:
    with pytest.raises(IntegrityError):
        parse_original_summary(text)


def config(enabled: bool, profile: str) -> str:
    return f"""[catalog]
GCatNum=0
starcatpath1=/private/optional/catalog
starcaton1=1
starcaton14=0
[default_chart]
ProjPole=0
HorizonOpaque=0
ShowPlanet=0
ShowNebulae=0
ShowStars={int(enabled)}
[main]
PrivateDir={profile}
"""


def test_optional_only_saved_config() -> None:
    assert (
        compare_optional_configs(
            config(False, "/off"), config(True, "/on"), "/private/optional/catalog", ("/off", "/on")
        )["active_supplements"]
        == []
    )


@pytest.mark.parametrize(
    "old,new",
    [
        ("starcaton14=0", "starcaton14=1"),
        ("GCatNum=0", "GCatNum=1"),
        ("/private/optional/catalog", "/cat/gaia-default"),
        ("ShowPlanet=0", "ShowPlanet=1"),
        ("ShowStars=1", "ShowStars=0"),
    ],
)
def test_optional_settings_cannot_hide_extra_catalogs_or_uncontrolled_changes(
    old: str, new: str
) -> None:
    with pytest.raises(IntegrityError):
        compare_optional_configs(
            config(False, "/off"),
            config(True, "/on").replace(old, new),
            "/private/optional/catalog",
            ("/off", "/on"),
        )


def test_chart_format_omits_global_paths_so_require_retained_private_configuration() -> None:
    before = config(False, "/off").replace("starcatpath1=/private/optional/catalog\n", "")
    after = config(True, "/on").replace("starcatpath1=/private/optional/catalog\n", "")
    with pytest.raises(IntegrityError):
        compare_optional_configs(before, after, "/private/optional/catalog", ("/off", "/on"))
    assert (
        compare_optional_configs(
            before,
            after,
            "/private/optional/catalog",
            ("/off", "/on"),
            (config(False, "/off"), config(True, "/on")),
        )["result"]
        == "pass"
    )
    with pytest.raises(IntegrityError):
        compare_optional_configs(
            before,
            after,
            "/private/optional/catalog",
            ("/off", "/on"),
            (
                config(False, "/off"),
                config(True, "/on").replace("/private/optional/catalog", "/cat/gaia-default"),
            ),
        )


def test_vm_export_requires_optional_driver(tmp_path: Path, repo_root: Path) -> None:
    from tests.test_vm import _build, _build_world, _candidate_tar

    world, _, _ = _build_world(tmp_path, candidate_tar=_candidate_tar(optional_driver=False))
    with pytest.raises(IntegrityError, match="optional catalog driver"):
        _build(world, tmp_path, repo_root)
    assert not any(name.startswith("cartes-build-") for name in world.vms)


def test_vm_exports_optional_driver_outside_candidate(tmp_path: Path, repo_root: Path) -> None:
    from cartes.optional_star_native import validate_driver
    from tests.test_vm import _build, _build_world

    world, _, _ = _build_world(tmp_path)
    result = _build(world, tmp_path, repo_root)
    assert (
        result.optional_star_driver
        == tmp_path / "out/staged/native-tests/optional-stars/optional-original-driver"
    )
    assert validate_driver(result.optional_star_driver) == result.optional_star_driver


@pytest.mark.parametrize(
    "checks",
    [
        [],
        [{"name": "catalog.optional_original", "kind": "manual", "result": "pass"}],
        [{"name": "catalog.optional_original", "kind": "automated", "result": "fail"}],
        [{"name": "catalog.optional_original", "kind": "automated", "result": "not_run"}],
        [{"name": "catalog.optional_original", "kind": "automated", "result": "pass"}] * 2,
    ],
)
def test_imported_report_cannot_omit_or_skip_optional_gate(checks: list[dict[str, str]]) -> None:
    from cartes.optional_star_native import require_report_check

    with pytest.raises(IntegrityError):
        require_report_check({"checks": checks})


def test_imported_report_requires_one_automated_optional_success() -> None:
    from cartes.optional_star_native import require_report_check

    require_report_check(
        {"checks": [{"name": "catalog.optional_original", "kind": "automated", "result": "pass"}]}
    )


def test_repeated_original_run_preserves_prior_evidence(tmp_path: Path) -> None:
    from unittest.mock import Mock

    from cartes.optional_star_native import run_original_summary
    from cartes.runner import Result, Runner

    def append(argv: list[str], **kwargs: object) -> Result:
        output = kwargs["stdout_path"]
        assert isinstance(output, Path)
        with output.open("a") as stream:
            stream.write(VALID)
        return Result(argv, 0, VALID, "")

    runner = Mock(spec=Runner)
    runner.run.side_effect = append
    for _ in range(2):
        assert run_original_summary(runner, ["driver"], tmp_path)["records"] == 117955
    assert (tmp_path / "original-vectors.txt").read_text() == VALID
    previous = list(tmp_path.glob("original-vectors.*.previous.txt"))
    assert len(previous) == 1
    assert previous[0].read_text() == VALID


def test_optional_render_uses_recognized_profile_version(tmp_path: Path) -> None:
    import configparser
    from typing import cast

    from cartes import branding
    from cartes.optional_star_native import render_optional_in_guest
    from cartes.vm import Guest
    from tests.branding_fixtures import write_source
    from tests.fakes import FakeRunner
    from tests.test_star_catalog_render import bitmap

    class FixtureGuest:
        def command(self, args: list[str]) -> list[str]:
            return ["GUEST", *args]

        def put(self, runner: FakeRunner, local: Path, remote: Path) -> None:
            settings = configparser.ConfigParser()
            settings.read_string(local.read_text())
            assert settings["main"].get("version") == PROFILE_CONFIG_VERSION
            assert settings["observatory"].get("obstz") == "Etc/UTC"

        def get(self, runner: FakeRunner, remote: Path, local: Path) -> None:
            enabled = "/stars-on/" in str(remote)
            if remote.suffix == ".bmp":
                local.write_bytes(bitmap(enabled))
            else:
                local.write_text(config(enabled, str(remote.parent)))

    identity = branding.load(write_source(tmp_path / "source"))
    runner = FakeRunner().on("GUEST", fn=lambda args: (0, "", ""))
    result = render_optional_in_guest(
        runner,
        cast(Guest, FixtureGuest()),
        Path("/guest/candidate"),
        identity,
        Path("/private/optional/catalog"),
        tmp_path / "output",
    )
    assert result["changed_pixels"] == 10000
    assert len([args for args in runner.calls if "--daemon" in args]) == 2
