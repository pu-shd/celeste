"""The in-guest GUI checker and its host side (cartes.native_gui)."""

from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

from cartes import native_gui

GUEST = Path(native_gui.__file__).parent / "guest"
SCRIPT = (GUEST / "native_gui.zsh").read_text()


def test_checker_covers_every_former_manual_question() -> None:
    from cartes.nativetest import MANUAL_PROMPTS

    assert set(native_gui.CHECK_NAMES) == set(MANUAL_PROMPTS)
    for name in native_gui.CHECK_NAMES:
        assert f"record {name} " in SCRIPT or f" {name}" in SCRIPT, name


def test_guest_files_ship_with_the_package() -> None:
    for name in native_gui.GUEST_FILES:
        assert native_gui.guest_file(name).startswith(
            b"#!/bin/zsh" if name.endswith("zsh") else b"//"
        )


@pytest.mark.parametrize(
    "raw,why",
    [
        ("", "no readable report"),
        ("{not json", "no readable report"),
        ('{"schema_version": 2, "checks": []}', "unknown format"),
        ("[]", "unknown format"),
    ],
)
def test_unreadable_report_fails_every_check(raw: str, why: str) -> None:
    """Fail closed: a report the host cannot read never passes a check."""
    checks = native_gui.parse_report(raw)
    assert [c.name for c in checks] == list(native_gui.CHECK_NAMES)
    assert all(c.result == "fail" and why in c.detail for c in checks)


def test_report_passes_only_explicit_passes() -> None:
    """Missing checks, unknown results and malformed entries all count as failures."""
    raw = json.dumps(
        {
            "schema_version": 1,
            "checks": [
                {"name": "render.default_chart", "result": "pass", "detail": "6024 sources"},
                {"name": "details.html", "result": "PASS", "detail": ""},
                {"name": "catalog.stars", "result": "pass", "detail": 3},
                "junk",
                {"name": "not.a.check", "result": "pass", "detail": ""},
            ],
        }
    )
    results = {c.name: c for c in native_gui.parse_report(raw)}
    assert results["render.default_chart"].result == "pass"
    assert results["details.html"].result == "fail"
    assert results["catalog.stars"].result == "fail"
    assert "did not report" in results["launch.varobs"].detail
    assert "not.a.check" not in results


def test_quarantined_target_requires_the_first_launch_check() -> None:
    target = native_gui.Target(Path("/A.app"), "a", Path("/V.app"), "v", "A", quarantined=True)
    checks = native_gui.parse_report(
        json.dumps(
            {
                "schema_version": 1,
                "checks": [
                    {"name": n, "result": "pass", "detail": ""} for n in native_gui.CHECK_NAMES
                ],
            }
        ),
        target.check_names,
    )
    results = {c.name: c.result for c in checks}
    assert results[native_gui.FIRST_LAUNCH] == "fail"


def test_start_command_detaches_without_holding_the_session() -> None:
    """Regression: wrapping the detach in /usr/bin/timeout kept the SSH session open
    until the timeout expired. The checker must be started in a background subshell
    under nohup, with stdin from /dev/null, and the command must return at once."""
    start = native_gui.START_SCRIPT
    assert start.startswith('cd "$1" || exit 2; ( /usr/bin/nohup /usr/bin/timeout')
    assert "</dev/null" in start and "& ); echo started" in start


# The test suite fails on skipped tests, and the Linux test container has neither zsh
# nor osascript, so the tests that need them exist only where the tools do (the Mac
# that runs the release, and ./scripts/test.sh --local there).
if shutil.which("zsh") is not None:

    def test_guest_script_parses() -> None:
        subprocess.run(["zsh", "-n", str(GUEST / "native_gui.zsh")], check=True)

    @pytest.mark.parametrize(
        "times,read",
        [
            ("1796989266.506939345 1796989266.197912809", True),
            ("1796989267.000000001 1796989266.999999999", True),
            ("1796989266.197805726 1796989266.197912809", False),
            ("1796989266.05 1796989266.4", False),
            ("", False),
            ("a b", False),
        ],
    )
    def test_thumbnail_read_after_write(times: str, read: bool) -> None:
        """Issue #47 evidence: a fixed app reads the Details thumbnail itself, which
        moves the file's access time past its modification time. The comparison keeps
        the nanoseconds (doubles do not) and treats anything unparsable as unread."""
        function = re.search(r"^read_after_write\(\) \{\n.*?^\}\n", SCRIPT, flags=re.M | re.S)
        assert function is not None
        result = subprocess.run(
            ["zsh", "-c", function.group(0) + 'read_after_write "$1"', "zsh", times],
            stdin=subprocess.DEVNULL,
            timeout=30,
            check=False,
        )
        assert (result.returncode == 0) is read

    NETSTAT_SERVER_TIME_WAIT = (
        "tcp4       0      0  127.0.0.1.49281        127.0.0.1.3292         TIME_WAIT\n"
        "tcp4       0      0  127.0.0.1.3292         127.0.0.1.49282        TIME_WAIT\n"
    )

    @pytest.mark.parametrize(
        "netstat,held",
        [
            (NETSTAT_SERVER_TIME_WAIT, True),
            ("tcp4       0      0  127.0.0.1.3292         *.*                    LISTEN\n", True),
            # Only the client side is left: it does not stop the app binding the port.
            (NETSTAT_SERVER_TIME_WAIT.splitlines(keepends=True)[0], False),
            ("tcp4       0      0  127.0.0.1.32920        *.*                    LISTEN\n", False),
            ("", False),
        ],
    )
    def test_port_held_reads_local_addresses(netstat: str, held: bool) -> None:
        """Regression: the 1.0.4 candidate failed dss.html_dialog because Celeste was
        reopened while the server's side of the SHUTDOWN connection was still in
        TIME_WAIT on 3292 (netstat output above, measured in the VM for 29s). The app
        then listened on a random port. port_held must see exactly that state."""
        function = re.search(r"^port_held\(\) \{.*?\n\}\n", SCRIPT, flags=re.M | re.S)
        assert function is not None
        result = subprocess.run(
            ["zsh", "-c", "PORT=3292\n" + function.group(0) + 'port_held "$1"', "zsh", netstat],
            stdin=subprocess.DEVNULL,
            timeout=30,
            check=False,
        )
        assert (result.returncode == 0) is held


def test_guest_script_waits_for_the_port_before_relaunching() -> None:
    """Every quit waits (bounded) until the command server port is free, so the next
    launch can bind it; a failed relaunch names the fallback port from the trace."""
    stop = SCRIPT[SCRIPT.index("stop_app() {") :]
    stop = stop[: stop.index("\n}\n")]
    assert stop.index("quit_app") < stop.index("wait_port_free")
    wait = SCRIPT[SCRIPT.index("wait_port_free() {") :]
    wait = wait[: wait.index("\n}\n")]
    assert "for i in {1..60}" in wait and "/usr/sbin/netstat" in wait
    assert SCRIPT.count("$(server_note)") == 3  # first start, DSS dialog, ESO mirror


def test_guest_script_bounds_every_wait_and_command() -> None:
    """Every loop that waits has a fixed iteration count or a SECONDS deadline, and
    external commands run under the t() helper or /usr/bin/timeout."""
    assert "set -euo pipefail" in SCRIPT
    for loop in re.findall(r"^\s*while (.+?); do", SCRIPT, flags=re.M):
        assert "SECONDS <" in loop, loop
    for line in SCRIPT.splitlines():
        stripped = line.strip()
        if re.match(r"^(/usr/bin/|/bin/)(open|osascript|log|nc|pkill|xattr)\b", stripped):
            pytest.fail(f"unbounded guest command: {stripped}")
    assert "/usr/bin/osascript -e" not in SCRIPT
    assert "System Events" not in SCRIPT.split("set -euo pipefail", 1)[1]


def test_guest_script_quits_the_app_through_its_command_server() -> None:
    """Regression: ending Celeste with SIGTERM left a crash report, which fails the
    run's crash check and raises a "quit unexpectedly" prompt. The checker quits with
    the command server's SHUTDOWN first and keeps signals as the fallback."""
    stop = SCRIPT[SCRIPT.index("quit_app() {") :]
    stop = stop[: stop.index("\n}\n")]
    assert stop.index("srv SHUTDOWN") < stop.index("/usr/bin/pkill -x")
    finish = SCRIPT[SCRIPT.index("finish() {") :]
    assert finish.index("stop_app") < finish.index("\n}\n")


def test_https_check_falls_back_to_the_eso_mirror_only_after_skyview_refuses() -> None:
    """Regression: the 1.0.5 candidate failed network.https_download because SkyView
    answered "500 Internal Server Error" to every request; the app was fine. After
    SkyView itself refuses, the same download is made from Celeste's own DSS 1 server
    (ESO) over HTTPS, with the same M 42 pass rule, and the report names the server."""
    mirror = re.search(r"^DSS_MIRROR='([^']+)'$", SCRIPT, flags=re.M)
    assert mirror is not None
    assert mirror.group(1).startswith("https://archive.eso.org/dss/dss/image?")
    check = SCRIPT[SCRIPT.index("check_https() {") :]
    check = check[: check.index("\n}\n")]
    # only a server refusal (an answer) switches servers; silence does not
    assert "if ! pdss_m42 && (( ${#REFUSALS} > 0 )); then" in check
    assert check.index("stop_app") < check.index('seed_profile "$DSS_MIRROR"')
    assert "the ESO DSS mirror over HTTPS (SkyView refused:" in check
    assert "(( sep <= 0.2 ))" in check


def test_guest_script_fails_fast_on_blocking_prompts() -> None:
    """Regression: a Gatekeeper first-launch prompt left the VM waiting for Open or
    Cancel. The checker must look for system prompts while it waits for the app and
    before every check, and fail the remaining checks naming the prompt."""
    start_app = SCRIPT[SCRIPT.index("start_app() {") : SCRIPT.index("png_ok() {")]
    assert "DIALOG=$(dialog_scan)" in start_app and "return 2" in start_app
    assert '(( rc == 2 )) && blocked "$DIALOG"' in SCRIPT
    loop = SCRIPT[SCRIPT.index("for step in check_render") :]
    assert loop.index("DIALOG=$(dialog_scan)") < loop.index("$step ||")
    blocked = SCRIPT[SCRIPT.index("blocked() {") :]
    blocked = blocked[: blocked.index("\n}\n")]
    assert "blocked by a system prompt" in blocked and "exit 0" in blocked
    # the window-list failure counts as a prompt instead of passing silently
    assert 'print -r -- "window list unavailable"' in SCRIPT


if sys.platform == "darwin" and shutil.which("osascript") is not None:

    def test_dialog_scan_reports_prompt_owners(tmp_path: Path) -> None:
        """The guest helper picks the windows of the agents that show blocking prompts
        (Gatekeeper's CoreServicesUIAgent here) out of a window list and ignores the
        app's own windows."""
        listing = tmp_path / "windows.json"
        listing.write_text(
            json.dumps(
                [
                    {
                        "kCGWindowOwnerName": "Celeste",
                        "kCGWindowOwnerPID": 501,
                        "kCGWindowLayer": 0,
                        "kCGWindowBounds": {"X": 0, "Y": 0, "Width": 800, "Height": 600},
                    },
                    {
                        "kCGWindowOwnerName": "CoreServicesUIAgent",
                        "kCGWindowOwnerPID": 77,
                        "kCGWindowLayer": 8,
                        "kCGWindowBounds": {"X": 0, "Y": 0, "Width": 410, "Height": 419},
                    },
                    {
                        "kCGWindowOwnerName": "UserNotificationCenter",
                        "kCGWindowOwnerPID": 78,
                        "kCGWindowLayer": 8,
                        "kCGWindowBounds": {"X": 0, "Y": 0, "Width": 20, "Height": 20},
                    },
                ]
            )
        )
        out = subprocess.run(
            [
                "/usr/bin/osascript",
                "-l",
                "JavaScript",
                str(GUEST / "native_gui.js"),
                "dialogs",
                str(listing),
            ],
            check=True,
            capture_output=True,
            text=True,
            stdin=subprocess.DEVNULL,
            timeout=60,
        ).stdout
        doc = json.loads(out)
        assert doc["ok"] is True
        assert doc["dialogs"] == [
            {
                "owner": "CoreServicesUIAgent",
                "pid": 77,
                "layer": 8,
                "width": 410,
                "height": 419,
                "title": "",
            }
        ]


class _Started:
    returncode = 1
    stdout = ""
    stderr = "refused"


class _Runner:
    def __init__(self) -> None:
        self.commands: list[list[str]] = []

    def run(self, argv: list[str], **_: object) -> _Started:
        self.commands.append(list(argv))
        return _Started()


class _Guest:
    name = "test-guest"

    def command(self, argv: list[str]) -> list[str]:
        return list(argv)

    def put(self, *_: object, **__: object) -> None:
        return None


def test_checker_seeds_the_settings_version_it_is_given(tmp_path: Path) -> None:
    """Regression: the checker seeded version=4.3t after SkyChart 4.3-5070 raised cdcver
    to 4.3u. Celeste took each run for an upgrade and held startup on its modal Release
    Notes window, so the chart stayed 10x10 and the planet, star and Details checks
    failed. The host passes the one settings version; the guest writes it."""
    from cartes import config

    runner = _Runner()
    target = native_gui.Target(
        app=Path("/Applications/Celeste.app"),
        executable="celeste",
        varobs=Path("/Applications/Celeste VarObs.app"),
        varobs_executable="varobs",
        profile="Celeste",
    )
    native_gui.run(runner, _Guest(), target, Path("/tmp/w"), tmp_path, notify=lambda _: None)  # type: ignore[arg-type]
    start = next(c for c in runner.commands if native_gui.START_SCRIPT in c)
    assert start[-1] == config.PROFILE_CONFIG_VERSION
    assert '"$9"' in native_gui.START_SCRIPT
    assert 'print -r -- "version=$CONFIG_VERSION"' in SCRIPT
    assert "version=4.3" not in SCRIPT


if shutil.which("zsh") is not None:

    @pytest.mark.parametrize("version", [None, "4.3u; rm -rf /", ""])
    def test_guest_script_requires_a_plain_settings_version(
        tmp_path: Path, version: str | None
    ) -> None:
        """Without a settings version, or with anything but one like 4.3u, the checker
        stops at its usage line before it touches a profile."""
        args = [str(tmp_path), "a", "b", "c", "d", "Profile", "plain"]
        if version is not None:
            args.append(version)
        result = subprocess.run(
            ["zsh", str(GUEST / "native_gui.zsh"), *args],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=30,
            check=False,
        )
        assert result.returncode == 2
        assert "usage: native_gui.zsh" in result.stderr
        assert not (tmp_path / "results").exists()
