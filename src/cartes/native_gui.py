"""Automated native GUI checks, run entirely inside the disposable test VM.

The questions an operator used to answer in the VM window (nativetest.MANUAL_PROMPTS)
are answered by a checker that runs once in the guest: guest/native_gui.zsh drives
the app through its own loopback command server (opted in through the throwaway
test profile only) and guest/native_gui.js analyses the pictures the app writes,
under the guest's own /usr/bin/osascript. The host never reads the VM display, sends
input or forwards ports. It only uses short, bounded SSH and SCP calls:

* copy the two checker files in (SCP, at most COPY_TIMEOUT seconds each);
* start the checker detached with nohup (one SSH call, at most SSH_TIMEOUT);
* poll for its done marker (one short SSH call every POLL_SECONDS);
* copy report.json, evidence.tar and run.log back (SCP, at most COPY_TIMEOUT each).

Every guest command also runs under the guest's /usr/bin/timeout with stdin from
/dev/null. Any timeout, transfer error or missing result becomes a failing check;
nothing here waits without a bound. A blocking system prompt in the guest (Gatekeeper,
privacy consent) makes the checker fail the remaining checks at once and name the
prompt instead of waiting for someone to answer it.
"""

from __future__ import annotations

import contextlib
import json
import subprocess
import time
from collections.abc import Callable, Sequence
from dataclasses import dataclass
from importlib import resources
from pathlib import Path
from typing import TYPE_CHECKING

from cartes import config
from cartes.boundary import Check
from cartes.errors import CartesError

if TYPE_CHECKING:
    from cartes.runner import Result, Runner
    from cartes.vm import Guest

# The former manual questions, in nativetest.MANUAL_PROMPTS order.
CHECK_NAMES = (
    "details.html",
    "dss.html_dialog",
    "render.default_chart",
    "ephemeris.planets",
    "catalog.stars",
    "xplanet.planet_image",
    "network.https_download",
    "telescope.indi_or_ascom_dialog",
    "launch.varobs",
)
# Reported in addition when the app under test is a quarantined download.
FIRST_LAUNCH = "gatekeeper.first_launch"
GUEST_FILES = ("native_gui.zsh", "native_gui.js")
GUEST_BUDGET = 900  # the checker stops itself after this many seconds
HOST_GRACE = 120  # extra time before the host gives up waiting for the done marker
SSH_TIMEOUT = 60  # any single SSH command
POLL_TIMEOUT = 30  # one poll for the done marker
COPY_TIMEOUT = 300  # one SCP transfer
POLL_SECONDS = 10.0
MAX_DETAIL = 1800

# Start the checker detached so no SSH session stays open while it runs: the
# subshell exits at once and the checker keeps running under nohup in the guest,
# bounded by /usr/bin/timeout. The start command itself is not wrapped in timeout:
# a timeout parent would keep the session open until the checker finished.
START_SCRIPT = (
    'cd "$1" || exit 2; '
    '( /usr/bin/nohup /usr/bin/timeout -k 10 "$2" /bin/zsh "$1/native_gui.zsh" '
    '"$1" "$3" "$4" "$5" "$6" "$7" "$8" "$9" </dev/null >"$1/run.log" 2>&1 & ); '
    "echo started"
)


class GuestTimeout(CartesError):
    pass


def bounded(
    runner: Runner,
    guest: Guest,
    argv: Sequence[str],
    *,
    check: bool = True,
    timeout: float = SSH_TIMEOUT,
) -> Result:
    """One SSH command bounded on both ends: the guest runs it under /usr/bin/timeout
    (stdin is /dev/null through ssh -n) and the host kills ssh after `timeout` seconds,
    raising GuestTimeout."""
    guest_limit = max(int(timeout) - 15, 5)
    try:
        return runner.run(
            guest.command(["/usr/bin/timeout", "-k", "5", str(guest_limit), *argv]),
            check=check,
            timeout=timeout,
        )
    except subprocess.TimeoutExpired as exc:
        raise GuestTimeout(
            f"guest command did not finish within {timeout:.0f}s: {argv[0]}"
        ) from exc


@dataclass(frozen=True)
class Target:
    """The app under test, in guest paths."""

    app: Path
    executable: str
    varobs: Path
    varobs_executable: str
    profile: str  # directory name under ~/Library/Application Support
    quarantined: bool = False  # a quarantined download: expect the first-launch prompt

    @property
    def check_names(self) -> tuple[str, ...]:
        return (FIRST_LAUNCH, *CHECK_NAMES) if self.quarantined else CHECK_NAMES


def guest_file(name: str) -> bytes:
    return (resources.files("cartes") / "guest" / name).read_bytes()


def _fail_all(names: Sequence[str], reason: str) -> list[Check]:
    return [Check(name, "fail", reason) for name in names]


def parse_report(raw: str, names: Sequence[str] = CHECK_NAMES) -> list[Check]:
    """Turn the guest report into one Check per expected name; anything missing,
    malformed or not explicitly passed is a failure."""
    try:
        doc = json.loads(raw)
    except ValueError:
        return _fail_all(names, "the guest checker wrote no readable report")
    if not isinstance(doc, dict) or doc.get("schema_version") != 1:
        return _fail_all(names, "the guest checker report has an unknown format")
    found: dict[str, Check] = {}
    items = doc.get("checks", [])
    for item in items if isinstance(items, list) else []:
        if not isinstance(item, dict):
            continue
        name, result, detail = item.get("name"), item.get("result"), item.get("detail", "")
        if isinstance(name, str) and name in names and isinstance(detail, str):
            found[name] = Check(name, "pass" if result == "pass" else "fail", detail[:MAX_DETAIL])
    return [
        found.get(name, Check(name, "fail", "the guest checker did not report this check"))
        for name in names
    ]


def run(
    runner: Runner,
    guest: Guest,
    target: Target,
    work: Path,
    evidence: Path,
    *,
    sleep: Callable[[float], None] = time.sleep,
    clock: Callable[[], float] = time.time,
    notify: Callable[[str], None] = print,
) -> list[Check]:
    """Run the checker in the guest and return one Check per former manual question
    (plus gatekeeper.first_launch for a quarantined download).

    `clock` is wall time on purpose: a monotonic clock stops while the host sleeps, which
    would let a wait outlive its bound.
    """
    try:
        return _run(runner, guest, target, work, evidence, sleep, clock, notify)
    except (subprocess.TimeoutExpired, CartesError, OSError) as error:
        return _fail_all(
            target.check_names, f"automated GUI checks could not run: {str(error)[:300]}"
        )


def _run(
    runner: Runner,
    guest: Guest,
    target: Target,
    work: Path,
    evidence: Path,
    sleep: Callable[[float], None],
    clock: Callable[[], float],
    notify: Callable[[str], None],
) -> list[Check]:
    names = target.check_names
    evidence.mkdir(parents=True, exist_ok=True)
    bounded(runner, guest, ["/bin/mkdir", "-p", str(work)])
    for name in GUEST_FILES:
        local = evidence / name
        local.write_bytes(guest_file(name))
        guest.put(runner, local, work / name, timeout=COPY_TIMEOUT)
    started = runner.run(
        guest.command(
            [
                "/bin/sh",
                "-c",
                START_SCRIPT,
                "sh",
                str(work),
                str(GUEST_BUDGET),
                str(target.app),
                target.executable,
                str(target.varobs),
                target.varobs_executable,
                target.profile,
                "quarantined" if target.quarantined else "plain",
                config.PROFILE_CONFIG_VERSION,
            ]
        ),
        check=False,
        timeout=SSH_TIMEOUT,
    )
    if started.returncode != 0 or "started" not in started.stdout:
        return _fail_all(names, f"the guest checker did not start: {started.stderr.strip()[-200:]}")
    notify(f"automated GUI checks running in {guest.name} (up to {GUEST_BUDGET}s)")
    deadline = clock() + GUEST_BUDGET + HOST_GRACE
    done = work / "done"
    while True:
        sleep(POLL_SECONDS)
        try:
            res = bounded(
                runner, guest, ["/bin/test", "-f", str(done)], check=False, timeout=POLL_TIMEOUT
            )
            if res.returncode == 0:
                break
        except GuestTimeout:
            pass  # one slow poll is not fatal; the deadline below still bounds the wait
        if clock() >= deadline:
            return _fail_all(
                names, f"the guest checker did not finish within {GUEST_BUDGET + HOST_GRACE}s"
            )
    report = evidence / "report.json"
    guest.get(runner, work / "report.json", report, timeout=COPY_TIMEOUT)
    # Evidence is kept when available; the report alone decides the result.
    for name in ("evidence.tar", "run.log"):
        with contextlib.suppress(subprocess.TimeoutExpired, CartesError):
            guest.get(runner, work / name, evidence / name, timeout=COPY_TIMEOUT)
    return parse_report(report.read_text(errors="replace"), names)
