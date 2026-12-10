"""Automated native GUI checks: pure logic, with a scripted screen instead of a VM."""

from __future__ import annotations

from collections.abc import Callable
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import numpy as np
import pytest

from cartes import nativeui
from cartes.boundary import Check
from cartes.screen_ocr import TextBox


def box(text: str, x: int = 100, y: int = 100, width: int = 80, height: int = 20) -> TextBox:
    return TextBox(text, x, y, width, height)


# Positions reported by Celeste 1.0.3 (DE441) in the test VM for TT 2026-12-10 23:22:47.
DE441_JUPITER = (9 + 58 / 60 + 6.20 / 3600, 13 + 17 / 60 + 51.0 / 3600)
DE441_MARS = (10 + 32 / 60 + 27.09 / 3600, 11 + 58 / 60 + 17.5 / 3600)


def test_independent_ephemeris_agrees_with_de441() -> None:
    """The Keplerian model is the independent reference for ephemeris.planets; it must
    sit well inside the 0.15 deg tolerance for correct output and outside it for a day's
    error in the date."""
    jd = nativeui.julian_date(2026, 12, 10, 23 + 22 / 60 + 47 / 3600)
    for name, (ra, dec) in (("Jupiter", DE441_JUPITER), ("Mars", DE441_MARS)):
        model = nativeui.approximate_radec_of_date(name, jd)
        assert nativeui.angular_separation(*model, ra, dec) < 0.05
    wrong_day = nativeui.approximate_radec_of_date("Mars", jd + 1)
    assert nativeui.angular_separation(*wrong_day, *DE441_MARS) > 0.15


def test_julian_date() -> None:
    assert nativeui.julian_date(2000, 1, 1, 12) == 2451545.0


def test_parse_found_reads_planet_reply() -> None:
    line = (
        ">\tChart_1 :\t 09h58m06.20s\t+13°17'51.0\"\t  P\tJupiter\tm: -2.3\t"
        "ephemeris:DE441\tdate:2026-12-11 00h21m38s  ( CET )\tTT:2026-12-10 23h22m47s"
    )
    found = nativeui.parse_found(line)
    assert found is not None
    assert (found.name, found.kind, found.ephemeris) == ("Jupiter", "P", "DE441")
    assert found.ra_hours == pytest.approx(DE441_JUPITER[0])
    assert found.dec_degrees == pytest.approx(DE441_JUPITER[1])
    assert found.jd_tt == pytest.approx(2461385.474155, abs=1e-6)
    south = nativeui.parse_found(" 05h36m37.90s\t-05°22'17.4\"\tC+N\tM 42\tm: 4.00")
    assert south is not None and south.dec_degrees < 0 and south.name == "M 42"
    assert nativeui.parse_found("OK! id=1 chart=Chart_1") is None


def test_search_by_name_can_match_a_nebula() -> None:
    """SEARCH Jupiter finds the Ghost of Jupiter nebula (type N); the planet check
    therefore uses FIND with the planet class and requires type P."""
    reply = (
        ">\tChart_1 :\t 10h24m46.08s\t-18°38'32.0\"\tN\tJupiter\t"
        "desc:Object too faint to show on the chart"
    )
    found = nativeui.parse_found(reply)
    assert found is not None and found.kind == "N"


def test_star_limit() -> None:
    assert nativeui.star_limit("OK! Alt/Az Mag:6.9/10.5,6.0' FOV:+120") == 6.9
    assert nativeui.star_limit("OK! no limit") is None


def test_vertical_scroller_finds_the_thumb() -> None:
    image = np.full((300, 200, 3), 250, dtype=np.uint8)
    image[40:160, 180:188] = 150  # thumb
    image[200:210, 20:120] = 150  # a short horizontal bar is not a scroller
    found = nativeui.vertical_scroller(image, 150, 0, 200, 300, 50)
    assert found is not None
    x, top, bottom = found
    assert 180 <= x < 188 and (top, bottom) == (40, 160)
    assert nativeui.vertical_scroller(image, 0, 0, 150, 300, 50) is None


@dataclass
class ScriptedDriver:
    """Stands in for nativeui.Driver: each read() returns the next scripted screen."""

    screens: list[list[TextBox]]
    running_after: int = 0
    clicks: list[tuple[int, int]] = field(default_factory=list)
    keys: list[tuple[str, ...]] = field(default_factory=list)
    saved: list[str] = field(default_factory=list)
    now: float = 0.0
    scale: int = 2
    reads: int = 0

    def read(self) -> tuple[Any, list[TextBox]]:
        screen = self.screens[min(self.reads, len(self.screens) - 1)]
        self.reads += 1
        return np.zeros((4, 4, 3), dtype=np.uint8), screen

    find = staticmethod(nativeui.Driver.find)

    def click(self, target: TextBox | tuple[int, int], count: int = 1) -> None:
        self.clicks.append(target.center if isinstance(target, TextBox) else target)

    def press(self, *keys: str) -> None:
        self.keys.append(keys)

    def save(self, name: str, image: Any) -> str:
        self.saved.append(name)
        return "f" * 64

    def sleep(self, seconds: float) -> None:
        self.now += seconds

    def clock(self) -> float:
        return self.now

    def running(self, process: str) -> bool:
        return self.reads < self.running_after


def test_first_run_assistant_is_completed_like_a_new_user() -> None:
    layout = box("Select your preference for the button layout", x=1394, y=135, width=530)
    screens = [
        [box("Celeste release notes"), box("Next >>", 1084, 735)],
        [box("Observatory database"), box("Internet localization"), box("OK", 1549, 1633)],
        [layout, box("This layout can be modified later using the menu", 1228, 819)],
        [box("Install object catalog"), box("Close", 2290, 1110)],
        [box("Celeste 1.0.4 - Chart_1", 900, 60)],
        [box("Celeste 1.0.4 - Chart_1", 900, 60)],
    ]
    driver = ScriptedDriver(screens)
    detail = nativeui.complete_first_run(driver)  # type: ignore[arg-type]
    assert "release notes, observatory, toolbar layout, catalog installer" in detail
    assert driver.clicks[0] == (1124, 745)
    layout_click = driver.clicks[2]
    assert layout_click == (layout.center[0] - 420, (135 + 819) // 2)
    assert driver.saved == ["first-run"]


def test_first_run_opens_a_quarantined_app() -> None:
    screens = [
        [box("“Celeste” is an app downloaded from the Internet."), box("Open", 900, 500)],
        [box("Celeste - Chart_1")],
        [box("Celeste - Chart_1")],
    ]
    driver = ScriptedDriver(screens)
    assert "gatekeeper open" in nativeui.complete_first_run(driver)  # type: ignore[arg-type]


def test_first_run_times_out_with_its_progress() -> None:
    driver = ScriptedDriver([[box("Something unexpected")]])
    with pytest.raises(nativeui.UIError, match="did not finish"):
        nativeui.complete_first_run(driver, timeout=10)  # type: ignore[arg-type]


def test_quit_answers_the_legacy_save_prompt() -> None:
    screens = [
        [box("Celeste - Chart_1")],
        [box("Save configuration now"), box("Yes", 1810, 1086)],
        [],
    ]
    driver = ScriptedDriver(screens, running_after=3)
    detail = nativeui.quit_app(driver, "celeste")  # type: ignore[arg-type]
    assert detail == "quit with Command-Q; save prompt answered"
    assert ("cmd", "q") in driver.keys
    assert (1850, 1096) in driver.clicks


def test_guard_records_failures_without_stopping() -> None:
    def broken() -> str:
        raise nativeui.UIError("no Details window")

    assert nativeui._guard("details.html", broken) == Check(
        "details.html", "fail", "no Details window"
    )
    assert nativeui._guard("x", lambda: "ok") == Check("x", "pass", "ok")


def test_run_checks_fails_every_check_when_the_app_cannot_be_driven(
    monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    calls: list[str] = []

    class Stub:
        target = nativeui.Target(
            Path("/Applications/Celeste.app"), "celeste", "celeste-varobs", tmp_path / "Celeste"
        )
        marker: Path | None = None

        def shell(self, script: str, *args: str, timeout: float = 120) -> Any:
            calls.append(script)

    monkeypatch.setattr(nativeui, "complete_first_run", lambda d: "steps: none")

    def no_quit(d: Any, process: str) -> str:
        raise nativeui.UIError("celeste did not quit")

    monkeypatch.setattr(nativeui, "quit_app", no_quit)
    checks = nativeui.run_checks(Stub())  # type: ignore[arg-type]
    assert [c.name for c in checks] == list(nativeui.CHECK_NAMES)
    assert all(c.result == "fail" for c in checks)
    assert "did not quit" in checks[0].detail


def test_run_checks_runs_every_check_after_a_failure(monkeypatch: pytest.MonkeyPatch) -> None:
    order: list[str] = []

    def make(name: str, fail: bool = False) -> Callable[[Any], str]:
        def check(d: Any) -> str:
            order.append(name)
            if fail:
                raise nativeui.UIError(f"{name} broke")
            return f"{name} ok"

        return check

    class Stub:
        target = nativeui.Target(Path("/A.app"), "celeste", "celeste-varobs", Path("/p/Celeste"))
        marker: Path | None = None

        def shell(self, script: str, *args: str, timeout: float = 120) -> Any:
            return None

    monkeypatch.setattr(nativeui, "complete_first_run", lambda d: "steps: none")
    monkeypatch.setattr(nativeui, "quit_app", lambda d, p: "quit")
    monkeypatch.setattr(nativeui, "relaunch_with_server", lambda d: "server after 1s")
    for fn in (
        "check_default_chart",
        "check_planets",
        "check_stars",
        "check_details",
        "check_planet_pictures",
        "check_telescope",
        "check_https_download",
        "check_dss_messages",
        "check_varobs",
    ):
        monkeypatch.setattr(nativeui, fn, make(fn, fail=fn == "check_details"))
    checks = nativeui.run_checks(Stub())  # type: ignore[arg-type]
    assert [c.name for c in checks] == list(nativeui.CHECK_NAMES)
    assert len(order) == 9
    assert {c.name: c.result for c in checks}["details.html"] == "fail"
    assert sum(c.result == "pass" for c in checks) == 9
    assert checks[0].detail == "steps: none; quit; server after 1s"


def test_planet_picture_score_threshold() -> None:
    assert nativeui._score("info.png 200x200 on screen with score 0.97 at 1,2") == 0.97
    assert nativeui._score("info.png: not written during this test") == 0.0


def test_star_limit_without_a_nebula_limit() -> None:
    """At narrow fields the info box reads ``Mag:10.0,1.0'`` (no ``/nebula`` part); the
    1.0.3 end-to-end run reported "limit None" and failed catalog.stars on it."""
    assert nativeui.star_limit("OK! Mag:10.0,1.0'") == 10.0


@pytest.mark.parametrize(
    "seen,wanted,same",
    [
        ("View", "View", True),
        ("Views", "View", True),  # what Vision read for the View menu title in the VM
        ("Vie", "View", True),
        ("Chart", "View", False),
        ("Edt", "Edit", True),
        ("Ed", "Edit", False),
        ("Fle", "Fla", False),  # short words need an exact match
    ],
)
def test_near_word(seen: str, wanted: str, same: bool) -> None:
    """Vision sometimes adds or drops a letter in short menu titles; the 1.0.3 run
    failed launch.varobs because it read "Views" and the View menu was not found."""
    assert nativeui.near_word(seen, wanted) is same
