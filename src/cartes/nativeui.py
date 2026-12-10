"""Automated GUI checks for the native release tests.

The questions an operator used to answer in the VM window (nativetest.MANUAL_PROMPTS)
are checked here with evidence instead:

* the VM display is read and driven through the Virtualization.framework VNC server
  (cartes.vnc), so the guest needs no Screen Recording or Accessibility permission;
* text on screen is recognized on the host (cartes.screen_ocr) to find dialogs, buttons,
  menu items and links by their labels;
* the app's own loopback command server (opted in through the profile for the second
  launch) moves the chart, identifies objects and saves chart images; replies and
  saved files are read over SSH;
* pictures the app writes (chart images, Xplanet renders, the DSS FITS download) are
  analysed on the host and, for the planet pictures, found again on the screenshot.

Every check records what it measured in its detail, and screenshots are kept in the
evidence directory with their SHA-256 in the detail.
"""

from __future__ import annotations

import hashlib
import math
import re
import threading
import time
from collections.abc import Callable, Iterator, Sequence
from contextlib import contextmanager
from dataclasses import dataclass, field
from pathlib import Path
from typing import TYPE_CHECKING

import numpy as np

from cartes import imaging
from cartes.boundary import Check
from cartes.errors import CartesError
from cartes.screen_ocr import Recognizer, TextBox
from cartes.vnc import Endpoint, VNCClient

if TYPE_CHECKING:
    from cartes.runner import Result, Runner
    from cartes.vm import Guest

DISPLAY_POINTS = (1600, 1000)
SERVER_PORT = 3292
# Checks this module answers; they replace the operator's y/n questions.
CHECK_NAMES = (
    "ui.first_run",
    "render.default_chart",
    "ephemeris.planets",
    "catalog.stars",
    "details.html",
    "xplanet.planet_image",
    "telescope.indi_or_ascom_dialog",
    "network.https_download",
    "dss.html_dialog",
    "launch.varobs",
)
# A fixed night at the default observatory (Geneva), so the sky, the planets above the
# horizon and the star counts do not depend on when the test runs.
CHART_DATE = "2026-03-20T21:00:00"
PLANETS = ("Mercury", "Venus", "Mars", "Jupiter", "Saturn", "Uranus", "Neptune")
_CONSTELLATION_NAMES = (
    "Andromeda Antlia Apus Aquarius Aquila Ara Aries Auriga Bootes Caelum Camelopardalis "
    "Cancer Capricornus Carina Cassiopeia Centaurus Cepheus Cetus Chamaeleon Circinus "
    "Columba Crater Crux Cygnus Delphinus Dorado Draco Equuleus Eridanus Fornax Gemini "
    "Grus Hercules Horologium Hydra Hydrus Indus Lacerta Leo Lepus Libra Lupus Lynx Lyra "
    "Mensa Microscopium Monoceros Musca Norma Octans Ophiuchus Orion Pavo Pegasus Perseus "
    "Phoenix Pictor Pisces Puppis Pyxis Reticulum Sagitta Sagittarius Scorpius Sculptor "
    "Scutum Serpens Sextans Taurus Telescopium Triangulum Tucana Vela Virgo Volans "
    "Vulpecula"
)
CONSTELLATIONS = frozenset(_CONSTELLATION_NAMES.split())
# Orion Nebula, J2000, for the DSS request and its FITS header check.
M42_J2000 = (83.8221, -5.3911)
RAW_TAG = re.compile(r"</?(?:b|br|p|div|a|font|html|body|table|td|tr)\b[^>]*>", re.IGNORECASE)
MATCH_SCORE = 0.8


class UIError(CartesError):
    """The app did not show what a check expected."""


@dataclass(frozen=True)
class Target:
    """The installed app under test, in guest paths."""

    bundle: Path
    executable: str
    varobs: str
    profile: Path


# --------------------------------------------------------------------------- ephemeris
# Approximate Keplerian elements (Standish, JPL, valid 1800-2050): a [au], e, I, L,
# longitude of perihelion, longitude of the node [deg], and their rates per century.
# They are independent of the application's DE441 ephemeris and accurate to a few
# arcminutes for the outer planets, so they catch a wrong date, time scale, frame or
# kernel but not small numerical differences.
ELEMENTS: dict[str, tuple[tuple[float, ...], tuple[float, ...]]] = {
    "EMB": (
        (1.00000261, 0.01671123, -0.00001531, 100.46457166, 102.93768193, 0.0),
        (0.00000562, -0.00004392, -0.01294668, 35999.37244981, 0.32327364, 0.0),
    ),
    "Mars": (
        (1.52371034, 0.09339410, 1.84969142, -4.55343205, -23.94362959, 49.55953891),
        (0.00001847, 0.00007882, -0.00813131, 19140.30268499, 0.44441088, -0.29257343),
    ),
    "Jupiter": (
        (5.20288700, 0.04838624, 1.30439695, 34.39644051, 14.72847983, 100.47390909),
        (-0.00011607, -0.00013253, -0.00183714, 3034.74612775, 0.21252668, 0.20469106),
    ),
    "Saturn": (
        (9.53667594, 0.05386179, 2.48599187, 49.95424423, 92.59887831, 113.66242448),
        (-0.00125060, -0.00050991, 0.00193609, 1222.49362201, -0.41897216, -0.28867794),
    ),
}
OBLIQUITY_J2000 = math.radians(23.43928)


def _heliocentric(name: str, centuries: float) -> np.ndarray:
    base, rate = ELEMENTS[name]
    a, e, inc, mean_long, peri, node = (b + r * centuries for b, r in zip(base, rate, strict=True))
    mean = math.radians((mean_long - peri + 180) % 360 - 180)
    ecc = mean + e * math.sin(mean)
    for _ in range(30):
        ecc -= (ecc - e * math.sin(ecc) - mean) / (1 - e * math.cos(ecc))
    xp, yp = a * (math.cos(ecc) - e), a * math.sqrt(1 - e * e) * math.sin(ecc)
    w, o, i = math.radians(peri - node), math.radians(node), math.radians(inc)
    x = (math.cos(w) * math.cos(o) - math.sin(w) * math.sin(o) * math.cos(i)) * xp + (
        -math.sin(w) * math.cos(o) - math.cos(w) * math.sin(o) * math.cos(i)
    ) * yp
    y = (math.cos(w) * math.sin(o) + math.sin(w) * math.cos(o) * math.cos(i)) * xp + (
        -math.sin(w) * math.sin(o) + math.cos(w) * math.cos(o) * math.cos(i)
    ) * yp
    z = math.sin(w) * math.sin(i) * xp + math.cos(w) * math.sin(i) * yp
    return np.array([x, y, z])


def approximate_radec_of_date(name: str, jd_tt: float) -> tuple[float, float]:
    """Geocentric RA [h] and Dec [deg] for the mean equator and equinox of date."""
    t = (jd_tt - 2451545.0) / 36525
    vec = _heliocentric(name, t) - _heliocentric("EMB", t)
    eps = OBLIQUITY_J2000
    eq = np.array(
        [vec[0], vec[1] * math.cos(eps) - vec[2] * math.sin(eps),
         vec[1] * math.sin(eps) + vec[2] * math.cos(eps)]
    )  # fmt: skip
    arc = math.radians(1 / 3600)
    zeta = (2306.2181 * t + 0.30188 * t * t + 0.017998 * t**3) * arc
    zed = (2306.2181 * t + 1.09468 * t * t + 0.018203 * t**3) * arc
    theta = (2004.3109 * t - 0.42665 * t * t - 0.041833 * t**3) * arc

    def rz(angle: float) -> np.ndarray:
        c, s = math.cos(angle), math.sin(angle)
        return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])

    def ry(angle: float) -> np.ndarray:
        c, s = math.cos(angle), math.sin(angle)
        return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])

    vec = rz(zed) @ ry(-theta) @ rz(zeta) @ eq
    ra = math.degrees(math.atan2(vec[1], vec[0])) % 360 / 15
    dec = math.degrees(math.atan2(vec[2], math.hypot(vec[0], vec[1])))
    return ra, dec


def angular_separation(ra1: float, dec1: float, ra2: float, dec2: float) -> float:
    """Separation in degrees of two positions given as RA [h], Dec [deg]."""
    a1, d1, a2, d2 = (math.radians(v) for v in (ra1 * 15, dec1, ra2 * 15, dec2))
    cos = math.sin(d1) * math.sin(d2) + math.cos(d1) * math.cos(d2) * math.cos(a1 - a2)
    return math.degrees(math.acos(max(-1.0, min(1.0, cos))))


def julian_date(year: int, month: int, day: int, hours: float) -> float:
    if month <= 2:
        year, month = year - 1, month + 12
    a = year // 100
    b = 2 - a + a // 4
    return (
        math.floor(365.25 * (year + 4716)) + math.floor(30.6001 * (month + 1)) + day + b - 1524.5
    ) + hours / 24


# --------------------------------------------------------------------------- replies

POSITION = re.compile(
    r"(\d{1,2})h(\d{2})m(\d{2}(?:\.\d+)?)s\s+([+-])(\d{1,2})°(\d{2})'(\d{2}(?:\.\d+)?)\"\s+"
    r"(\S+)\s+(.+?)\t"
)
TT_FIELD = re.compile(r"TT:(\d{4})-(\d{2})-(\d{2}) (\d{2})h(\d{2})m(\d{2})s")


@dataclass(frozen=True)
class Found:
    name: str
    kind: str
    ra_hours: float
    dec_degrees: float
    jd_tt: float | None
    ephemeris: str | None


def parse_found(line: str) -> Found | None:
    """Parse a FIND/SEARCH reply such as
    ``>\\tChart_1 :\\t 09h58m06.20s\\t+13°17'51.0"\\t  P\\tJupiter\\tm: -2.3...``."""
    match = POSITION.search(line)
    if match is None:
        return None
    h, m, s, sign, d, dm, ds, kind, name = match.groups()
    ra = int(h) + int(m) / 60 + float(s) / 3600
    dec = (int(d) + int(dm) / 60 + float(ds) / 3600) * (-1 if sign == "-" else 1)
    tt = TT_FIELD.search(line)
    jd = None
    if tt is not None:
        year, month, day, hh, mm, ss = (int(v) for v in tt.groups())
        jd = julian_date(year, month, day, hh + mm / 60 + ss / 3600)
    eph = re.search(r"ephemeris:(\S+)", line)
    return Found(name.strip(), kind, ra, dec, jd, eph.group(1) if eph else None)


def star_limit(info: str) -> float | None:
    """Star magnitude limit from the chart information box: ``Mag:6.9/10.5,6.0'``, or
    ``Mag:10.0,1.0'`` when no nebula limit applies."""
    match = re.search(r"Mag:\s*(-?\d+(?:\.\d+)?)[/,]", info)
    return float(match.group(1)) if match else None


def near_word(seen: str, wanted: str) -> bool:
    """OCR of short menu titles sometimes adds or drops one letter ("Views" for
    "View"); accept one edit for words of four letters or more."""
    if seen == wanted:
        return True
    if len(wanted) < 4 or abs(len(seen) - len(wanted)) > 1:
        return False
    previous = list(range(len(wanted) + 1))
    for i, a in enumerate(seen, 1):
        current = [i]
        for j, b in enumerate(wanted, 1):
            current.append(min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + (a != b)))
        previous = current
    return previous[-1] <= 1


def vertical_scroller(
    image: imaging.Image, left: int, top: int, right: int, bottom: int, min_run: int
) -> tuple[int, int, int] | None:
    """Find a scroll-bar thumb: the column of mid-grey, unsaturated pixels with the
    longest vertical run in the box. Returns (x, run_top, run_bottom)."""
    region = image[top:bottom, left:right].astype(np.int16)
    if region.size == 0:
        return None
    level = region.mean(axis=2)
    chroma = region.max(axis=2) - region.min(axis=2)
    thumb = (level > 90) & (level < 215) & (chroma < 18)
    best: tuple[int, int, int] | None = None
    best_len = 0
    for column in range(thumb.shape[1]):
        run_start, run = 0, 0
        for row in range(thumb.shape[0] + 1):
            if row < thumb.shape[0] and thumb[row, column]:
                if run == 0:
                    run_start = row
                run += 1
                continue
            if run > best_len:
                best_len = run
                best = (left + column, top + run_start, top + run_start + run)
            run = 0
    return best if best_len >= min_run else None


# --------------------------------------------------------------------------- driver


@dataclass
class Driver:
    """One VNC session plus SSH and command-server access to the guest under test."""

    runner: Runner
    guest: Guest
    endpoint: Endpoint
    recognizer: Recognizer
    evidence: Path
    target: Target
    sleep: Callable[[float], None] = time.sleep
    clock: Callable[[], float] = time.monotonic
    client: VNCClient | None = None
    marker: Path | None = None
    notes: dict[str, str] = field(default_factory=dict)

    # -- screen
    def _client(self) -> VNCClient:
        if self.client is None:
            self.client = VNCClient(self.endpoint)
        return self.client

    def close(self) -> None:
        if self.client is not None:
            self.client.close()
            self.client = None

    def frame(self) -> imaging.Image:
        try:
            return self._client().capture()
        except (OSError, CartesError):
            self.close()
            return self._client().capture()

    @property
    def scale(self) -> int:
        width: int = self._client().width
        return max(1, round(width / DISPLAY_POINTS[0]))

    def read(self) -> tuple[imaging.Image, list[TextBox]]:
        image = self.frame()
        return image, self.recognizer.read(image)

    @staticmethod
    def find(boxes: Sequence[TextBox], pattern: str) -> list[TextBox]:
        rx = re.compile(pattern)
        return [b for b in boxes if rx.search(b.text)]

    def wait_text(
        self, pattern: str, timeout: float, *, region: tuple[int, int, int, int] | None = None
    ) -> tuple[imaging.Image, list[TextBox], TextBox]:
        deadline = self.clock() + timeout
        while True:
            image, boxes = self.read()
            hits = [b for b in self.find(boxes, pattern) if region is None or b.inside(*region)]
            if hits:
                return image, boxes, hits[0]
            if self.clock() >= deadline:
                raise UIError(f"{pattern!r} did not appear within {timeout:.0f}s")
            self.sleep(1.0)

    def click(self, box: TextBox | tuple[int, int], count: int = 1) -> None:
        x, y = box.center if isinstance(box, TextBox) else box
        self._client().click(x, y, count=count)

    def press(self, *keys: str) -> None:
        self._client().press(*keys)

    def drag(self, x: int, y: int, to_y: int) -> None:
        client = self._client()
        client.pointer(x, y, 0)
        self.sleep(0.2)
        client.pointer(x, y, 1)
        step = max(1, abs(to_y - y) // 20)
        for value in range(y, to_y, step if to_y > y else -step):
            client.pointer(x, value, 1)
            self.sleep(0.02)
        client.pointer(x, to_y, 0)
        self.sleep(0.8)

    def menu(self, title: str, item: str) -> None:
        bar = 22 * self.scale
        for _ in range(2):
            _, boxes = self.read()
            heads = [b for b in boxes if b.y < bar and near_word(b.text.strip(), title)]
            if not heads:
                raise UIError(f"menu {title!r} not in the menu bar")
            self.click(heads[0])
            self.sleep(1.5)
            _, boxes = self.read()
            items = [b for b in self.find(boxes, item) if b.y > bar]
            if items:
                self.click(items[0])
                return
            self.press("escape")
            self.sleep(0.5)
        raise UIError(f"menu item {item!r} not found under {title!r}")

    def save(self, name: str, image: imaging.Image) -> str:
        """Keep a half-resolution screenshot as evidence and return its SHA-256."""
        self.evidence.mkdir(parents=True, exist_ok=True)
        data = imaging.encode_png(imaging.downscale(image, self.scale))
        (self.evidence / f"{name}.png").write_bytes(data)
        return hashlib.sha256(data).hexdigest()

    # -- guest
    def shell(self, script: str, *args: str, timeout: float = 120) -> Result:
        argv = ["/bin/sh", "-c", script, "sh", *args]
        return self.runner.run(self.guest.command(argv), check=False, timeout=timeout)

    def running(self, process: str) -> bool:
        return self.shell('/usr/bin/pgrep -x "$1" >/dev/null', process).returncode == 0

    def server(self, *commands: str, wait: float = 3.0) -> list[str]:
        payload = "".join(c + "\r\n" for c in commands)
        script = '(printf %s "$1"; /bin/sleep "$2") | /usr/bin/nc -w "$3" 127.0.0.1 "$4"'
        res = self.shell(
            script, payload, f"{wait:g}", f"{wait + 10:g}", str(SERVER_PORT), timeout=wait + 60
        )
        if res.returncode != 0 and not res.stdout:
            raise UIError(f"command server did not answer {commands[0].split()[0]}")
        return [line.strip("\r") for line in res.stdout.splitlines() if line.strip()]

    def fetch(self, remote: Path, name: str) -> bytes:
        local = self.evidence / name
        self.evidence.mkdir(parents=True, exist_ok=True)
        self.guest.get(self.runner, remote, local)
        return local.read_bytes()

    def fresh(self, remote: Path) -> bool:
        if self.marker is None:
            return True
        return self.shell('/bin/test "$1" -nt "$2"', str(remote), str(self.marker)).returncode == 0


# --------------------------------------------------------------------------- session


def _guard(name: str, check: Callable[[], str]) -> Check:
    try:
        return Check(name, "pass", check())
    except (CartesError, OSError, ValueError) as error:
        return Check(name, "fail", str(error)[:600])


def complete_first_run(d: Driver, timeout: float = 240) -> str:
    """Step through the first-launch assistant the way a new user would."""
    steps: list[str] = []
    settled = 0
    deadline = d.clock() + timeout
    while d.clock() < deadline:
        image, boxes = d.read()
        if hits := d.find(boxes, r"downloaded from the Internet|Are you sure you want to open"):
            button = d.find(boxes, r"^Open$")
            if button:
                d.click(button[-1])
                steps.append("gatekeeper open")
        elif hits := d.find(boxes, r"^Next\s*>>"):
            d.click(hits[0])
            steps.append("release notes")
        elif d.find(boxes, r"^Observatory database$|^Internet localization$") and (
            hits := d.find(boxes, r"^OK$")
        ):
            d.click(hits[0])
            steps.append("observatory")
        elif hits := d.find(boxes, r"^Select your preference for the button layout"):
            title = hits[0]
            bottom = d.find(boxes, r"This layout can be modified later")
            below = bottom[0].y if bottom else title.y + 340 * d.scale
            d.click((title.center[0] - 210 * d.scale, (title.y + below) // 2))
            steps.append("toolbar layout")
        elif d.find(boxes, r"^Install object catalog$") and (hits := d.find(boxes, r"^Close$")):
            d.click(hits[-1])
            steps.append("catalog installer")
        elif hits := d.find(boxes, r"^Save configuration now$"):
            yes = d.find(boxes, r"^Yes$")
            if yes:
                d.click(yes[0])
                steps.append("save prompt")
        elif d.find(boxes, r"Chart_1"):
            settled += 1
            if settled >= 2:
                digest = d.save("first-run", image)
                return (
                    f"steps: {', '.join(steps) or 'none'}; chart window shown; screenshot {digest}"
                )
            d.sleep(2)
            continue
        settled = 0
        d.sleep(2)
    raise UIError(f"first-launch assistant did not finish; steps so far: {steps}")


def quit_app(d: Driver, process: str, timeout: float = 60) -> str:
    """Quit with Command-Q, answering a save prompt if the release still shows one."""
    _, boxes = d.read()
    titles = d.find(boxes, r"Chart_1")
    if titles:
        d.click(titles[0])
        d.sleep(0.5)
    d.press("cmd", "q")
    answered = False
    deadline = d.clock() + timeout
    while d.clock() < deadline:
        if not d.running(process):
            return "quit with Command-Q" + ("; save prompt answered" if answered else "")
        _, boxes = d.read()
        yes = d.find(boxes, r"^Yes$") if d.find(boxes, r"Save configuration") else []
        if yes:
            d.click(yes[0])
            answered = True
        d.sleep(1)
    raise UIError(f"{process} did not quit after Command-Q")


ENABLE_SERVER = r"""
ini="$1/skychart.ini"
/bin/test -f "$ini" || { echo "no profile written at $ini"; exit 3; }
if /usr/bin/grep -q '^AutostartServerOptIn=' "$ini"; then
  /usr/bin/sed -i '' 's/^AutostartServerOptIn=.*/AutostartServerOptIn=1/' "$ini"
else
  /usr/bin/sed -i '' '/^\[main\]$/a\
AutostartServerOptIn=1
' "$ini"
fi
/usr/bin/grep -q '^AutostartServerOptIn=1$' "$ini" || { echo "opt-in not written"; exit 4; }
/usr/bin/open -n "$2" || exit 5
i=0
while [ "$i" -lt 120 ]; do
  /usr/bin/nc -z 127.0.0.1 "$3" 2>/dev/null && { echo "server after ${i}s"; exit 0; }
  /bin/sleep 1; i=$((i + 1))
done
echo "command server did not start"; exit 6
"""


def relaunch_with_server(d: Driver) -> str:
    res = d.shell(
        ENABLE_SERVER, str(d.target.profile), str(d.target.bundle), str(SERVER_PORT), timeout=240
    )
    if res.returncode != 0:
        raise UIError(f"relaunch with the command server failed: {res.stdout.strip()}")
    d.wait_text(r"Chart_1", 60)
    return res.stdout.strip()


def save_chart(d: Driver, name: str) -> imaging.Image:
    remote = d.target.profile.parent.parent.parent / "ui-evidence" / f"{name}.png"
    d.shell('/bin/mkdir -p "$(/usr/bin/dirname "$1")"; /bin/rm -f "$1"', str(remote))
    d.server("REDRAW", f"SAVEIMG PNG {remote} 95", wait=4)
    return imaging.decode_png(d.fetch(remote, f"{name}.png"))


def check_default_chart(d: Driver) -> str:
    image, _ = d.read()
    shown = d.save("default-chart", image)
    d.server(f"SETDATE {CHART_DATE}", wait=3)
    chart = save_chart(d, "chart-night")
    stars = imaging.point_sources(chart)
    labels = d.recognizer.read(chart)
    names = sorted({b.text.strip() for b in labels if b.text.strip() in CONSTELLATIONS})
    grid = [b.text for b in labels if re.search(r"\d+°\d{2}'", b.text)]
    problems = []
    if chart.shape[0] < 300 or chart.shape[1] < 400:
        problems.append(f"chart image only {chart.shape[1]}x{chart.shape[0]}")
    if stars < 150:
        problems.append(f"only {stars} stars")
    if len(names) < 3:
        problems.append(f"constellation labels {names}")
    if len(grid) < 2:
        problems.append(f"grid labels {grid}")
    summary = (
        f"{chart.shape[1]}x{chart.shape[0]} chart at {CHART_DATE}: {stars} stars, "
        f"constellation labels {', '.join(names[:6])}, {len(grid)} grid labels; "
        f"screenshot {shown}"
    )
    if problems:
        raise UIError("; ".join(problems) + "; " + summary)
    return summary


def check_planets(d: Driver) -> str:
    found: dict[str, Found] = {}
    for name in PLANETS:
        for line in d.server(f"FIND 8 {name}", wait=2):
            item = parse_found(line)
            if item is not None and item.name == name and item.kind == "P":
                found[name] = item
                break
    missing = [n for n in PLANETS if n not in found]
    if missing:
        raise UIError(f"FIND did not return {missing}")
    errors = []
    for name in ("Mars", "Jupiter", "Saturn"):
        item = found[name]
        if item.jd_tt is None:
            raise UIError(f"{name} reply has no TT date")
        ra, dec = approximate_radec_of_date(name, item.jd_tt)
        errors.append((name, angular_separation(ra, dec, item.ra_hours, item.dec_degrees)))
    bad = [f"{n} off by {e:.2f}°" for n, e in errors if e > 0.15]
    jupiter = found["Jupiter"]
    d.server(
        "SETPROJ EQUAT",
        f"SETRA {jupiter.ra_hours:.5f}",
        f"SETDEC {jupiter.dec_degrees:.5f}",
        "SETFOV 10",
        wait=3,
    )
    chart = save_chart(d, "chart-jupiter")
    h, w = chart.shape[:2]
    centre = imaging.grey(
        chart[h // 2 - h // 20 : h // 2 + h // 20, w // 2 - w // 20 : w // 2 + w // 20]
    )
    drawn = int((centre > 150).sum())
    # OCR reads the planet disk beside the label as a bullet ("•Jupiter").
    label = any(re.search(r"(^|\W)Jupiter$", b.text.strip()) for b in d.recognizer.read(chart))
    if drawn < 4:
        bad.append(f"no planet disk at the chart centre ({drawn} bright px)")
    if not label:
        bad.append("no Jupiter label on the chart")
    detail = (
        f"FIND returned {len(found)} planets ({found['Jupiter'].ephemeris}); offsets from "
        "independent Keplerian positions: "
        + ", ".join(f"{n} {e * 60:.1f}'" for n, e in errors)
        + f"; Jupiter drawn at chart centre ({drawn} bright px, labelled)"
    )
    if bad:
        raise UIError("; ".join(bad) + "; " + detail)
    d.notes["jupiter"] = f"{jupiter.ra_hours:.5f} {jupiter.dec_degrees:.5f}"
    return detail


def check_stars(d: Driver) -> str:
    d.server("SETPROJ EQUAT", "SETRA 5.6", "SETDEC -1", "SETFOV 20", wait=3)
    wide = save_chart(d, "stars-20deg")
    wide_limit = star_limit(" ".join(d.server("GETINFOBOX", wait=2)))
    d.server("SETFOV 4", wait=3)
    narrow = save_chart(d, "stars-4deg")
    narrow_limit = star_limit(" ".join(d.server("GETINFOBOX", wait=2)))
    h, w = wide.shape[:2]
    centre = wide[h // 2 - h // 10 : h // 2 + h // 10, w // 2 - w // 10 : w // 2 + w // 10]
    before, after = imaging.point_sources(centre), imaging.point_sources(narrow)
    detail = (
        f"central 4° of the 20° field: {before} stars (limit {wide_limit}); "
        f"same field zoomed to 4°: {after} stars (limit {narrow_limit})"
    )
    if after < max(2 * before, before + 20):
        raise UIError("zooming in did not show additional stars; " + detail)
    if wide_limit is None or narrow_limit is None or narrow_limit <= wide_limit:
        raise UIError("the star magnitude limit did not deepen; " + detail)
    return detail


def _details_box(boxes: Sequence[TextBox], scale: int) -> tuple[int, int, int, int]:
    titles = [b for b in boxes if b.text.strip() == "Details"]
    if not titles:
        raise UIError("Details window not on screen")
    t = titles[0]
    return (t.center[0] - 250 * scale, t.y, t.center[0] + 235 * scale, t.y + 520 * scale)


def _scroll_to_end(d: Driver, region: tuple[int, int, int, int]) -> None:
    image = d.frame()
    _, top, right, bottom = region
    s = d.scale
    found = vertical_scroller(image, right - 40 * s, top + 40 * s, right, bottom, 25 * s)
    if found is None:
        raise UIError("no scroll bar in the Details window")
    x, run_top, run_bottom = found
    d.drag(x, (run_top + run_bottom) // 2, bottom + 200 * s)


def check_details(d: Driver) -> str:
    position = d.notes.get("jupiter")
    if position is None:
        found = [parse_found(line) for line in d.server("FIND 8 Jupiter", wait=2)]
        jupiter = next((f for f in found if f is not None and f.name == "Jupiter"), None)
        if jupiter is None:
            raise UIError("FIND did not return Jupiter")
        position = f"{jupiter.ra_hours:.5f} {jupiter.dec_degrees:.5f}"
    ra, dec = position.split()
    d.server("SETPROJ EQUAT", f"SETRA {ra}", f"SETDEC {dec}", "SETFOV 5", "REDRAW", wait=3)
    d.server("IDCENTER", wait=3)
    image, boxes, _ = d.wait_text(r"^Magnitude:", 30)
    region = _details_box(boxes, d.scale)
    inside = [b for b in boxes if b.inside(*region)]
    texts = [b.text for b in inside]
    for needed in (r"^Jupiter$", r"^Magnitude:", r"^Diameter:", r"^Distance:"):
        if not any(re.search(needed, t) for t in texts):
            raise UIError(f"Details for Jupiter lacks {needed}; saw {texts[:12]}")
    raw = [t for t in texts if RAW_TAG.search(t)]
    if raw:
        raise UIError(f"Details shows raw HTML tags: {raw[:3]}")
    shown = d.save("details-jupiter", image)
    # The planet thumbnail is judged by xplanet.planet_image; keep its score.
    d.notes["thumbnail"] = _thumbnail_score(d, image, "info.png", "details-thumbnail.png")
    _scroll_to_end(d, region)
    image, boxes = d.read()
    later = [
        b.text for b in boxes if b.inside(*region) and re.search(r"^(Rise|Transit|Set):", b.text)
    ]
    if not later:
        raise UIError("scrolling the Details window did not reveal the rise/set lines")
    scrolled = d.save("details-scrolled", image)

    d.server("SEARCH M42", "IDCENTER", wait=3)
    image, boxes, _ = d.wait_text(r"^M 42$", 30)
    region = _details_box(boxes, d.scale)
    body = [b for b in d.find(boxes, r"^(Magnitude|Dimension|Constellation):") if b.inside(*region)]
    if not body:
        raise UIError("Details for M 42 has no data lines")
    left, top, right, bottom = region

    def highlighted(img: imaging.Image) -> int:
        part = img[top:bottom, left:right].astype(np.int16)
        return int(((part[:, :, 2] > 170) & (part[:, :, 2] - part[:, :, 0] > 50)).sum())

    before = highlighted(image)
    d.click((body[0].x + 4 * d.scale, body[0].center[1]))
    d.press("cmd", "a")
    d.sleep(0.8)
    selected = d.frame()
    after = highlighted(selected)
    if after < max(5 * before, before + 2000):
        raise UIError(f"select-all did not highlight the Details text ({before} -> {after} px)")
    selection = d.save("details-selected", selected)
    d.press("cmd", "c")
    _scroll_to_end(d, region)
    _, boxes = d.read()
    lines = [b for b in d.find(boxes, r"^Search by name") if b.inside(*region)]
    words = [w for line in lines for w in line.words if w.text.lower().startswith("simbad")]
    if not words:
        raise UIError("no Simbad link in the Details window")
    d.click(words[0])
    image, boxes, _ = d.wait_text(r"(?i)simbad\.", 60)
    if not d.running("Safari"):
        raise UIError("the Simbad link did not open the browser")
    link = d.save("details-link", image)
    d.press("cmd", "l")
    d.press("cmd", "v")
    d.sleep(1.5)
    image, boxes = d.read()
    pasted = [
        b.text
        for b in d.find(boxes, r"M 42|Cluster and nebula|Orion Nebula")
        if not b.inside(*region)
    ]
    paste = d.save("details-pasted", image)
    d.press("escape")
    d.press("cmd", "q")
    d.sleep(2)
    d.shell("/usr/bin/pkill -x Safari; exit 0")
    if not pasted:
        raise UIError("text copied from Details did not paste into the browser")
    return (
        f"Jupiter details rendered without raw tags (screenshot {shown}); scrolling reached "
        f"{later[0]!r} ({scrolled}); M 42 select-all highlighted {after} px ({selection}); "
        f"copied text pasted as {pasted[0][:40]!r} ({paste}); Simbad link opened Safari ({link})"
    )


def _thumbnail_score(d: Driver, image: imaging.Image, name: str, local: str) -> str:
    remote = d.target.profile / "tmp" / name
    if not d.fresh(remote):
        return f"{name}: not written during this test"
    picture = imaging.decode_png(d.fetch(remote, local))
    crop = imaging.subject_crop(picture)
    if crop.shape[0] < 40 or crop.shape[1] < 40:
        return f"{name}: planet only {crop.shape[1]}x{crop.shape[0]} px"
    score, x, y = imaging.find_picture(imaging.downscale(image, d.scale), crop)
    return (
        f"{name} {picture.shape[1]}x{picture.shape[0]} on screen with score {score:.2f} at {x},{y}"
    )


def _score(note: str) -> float:
    match = re.search(r"score (\d\.\d+)", note)
    return float(match.group(1)) if match else 0.0


def check_planet_pictures(d: Driver) -> str:
    details = d.notes.get("thumbnail", "Details thumbnail not checked")
    d.server("PLANETINFO 5", wait=3)
    _, boxes, _ = d.wait_text(r"^Solar System Information$", 30)
    nexts = d.find(boxes, r"^Next\s*>>")
    if not nexts:
        raise UIError("Solar System Information has no Next button")
    d.click(nexts[0])
    d.wait_text(r"^FOV:", 30)
    d.sleep(4)
    image = d.frame()
    window = _thumbnail_score(d, image, "info2.png", "solar-system-jupiter.png")
    shown = d.save("solar-system-jupiter", image)
    d.server("PLANETINFO OFF", wait=1)
    detail = f"Details pane: {details}; Solar System Information: {window} (screenshot {shown})"
    if _score(details) < MATCH_SCORE or _score(window) < MATCH_SCORE:
        raise UIError("planet picture not shown; " + detail)
    return detail


def check_telescope(d: Driver) -> str:
    d.server("CONNECTTELESCOPE", wait=2)
    image, boxes, _ = d.wait_text(r"^Telescope interface$", 30)
    fields = [b.text for b in d.find(boxes, r"INDI server host|INDI server port|ASCOM")]
    if not fields:
        raise UIError("telescope settings show no INDI or ASCOM fields")
    if not d.running(d.target.executable):
        raise UIError("the app exited after opening the telescope settings")
    shown = d.save("telescope", image)
    hide = d.find(boxes, r"^Hide$")
    if hide:
        d.click(hide[0])
    return f"Telescope interface opened with {', '.join(fields[:3])} (screenshot {shown})"


DSS_FILE = r"""
f="$1"
i=0
while [ "$i" -lt "$2" ]; do
  if /bin/test -f "$f" && /bin/test "$f" -nt "$3"; then
    size=$(/usr/bin/stat -f %z "$f")
    [ "$size" -gt 100000 ] && { echo "$size"; exit 0; }
  fi
  /bin/sleep 2; i=$((i + 2))
done
exit 1
"""


def _request_dss(d: Driver, fov: str) -> tuple[imaging.Image, list[TextBox]]:
    d.server("SEARCH M42", "SETPROJ EQUAT", f"SETFOV {fov}", "REDRAW", wait=3)
    d.server("PDSS", wait=2)
    image, boxes, _ = d.wait_text(r"^Download File$", 30)
    url = d.find(boxes, r"^https://")
    if not url:
        raise UIError("the DSS dialog shows no HTTPS address")
    download = d.find(boxes, r"^Download$")
    if not download:
        raise UIError("the DSS dialog has no Download button")
    d.click(download[0])
    return image, boxes


def check_https_download(d: Driver) -> str:
    pictures = d.target.profile / "pictures"
    fits = pictures / "$temp.fit"
    d.shell('/bin/rm -f "$1"', str(fits))
    marker = d.target.profile / ".dss-marker"
    d.shell('/usr/bin/touch "$1"', str(marker))
    _, boxes = _request_dss(d, "0.25")
    host = re.match(r"https://([^/]+)", d.find(boxes, r"^https://")[0].text)
    res = d.shell(DSS_FILE, str(fits), "240", str(marker), timeout=300)
    if res.returncode != 0:
        image = d.frame()
        raise UIError(
            f"no DSS image arrived over HTTPS (screenshot {d.save('dss-download', image)})"
        )
    header = imaging.fits_header(d.fetch(fits, "dss.fits"))
    ra, dec = float(header.get("CRVAL1", "nan")), float(header.get("CRVAL2", "nan"))
    offset = angular_separation(ra / 15, dec, M42_J2000[0] / 15, M42_J2000[1])
    if header.get("SIMPLE") != "T" or header.get("NAXIS") != "2" or not offset < 0.5:
        raise UIError(f"downloaded FITS is not the requested field: {header}")
    d.sleep(3)
    shown = d.save("dss-download", d.frame())
    return (
        f"{res.stdout.strip()} byte DSS FITS from https://{host.group(1) if host else '?'}, "
        f"centre {offset * 60:.1f}' from M 42 (screenshot {shown})"
    )


def check_dss_messages(d: Driver) -> str:
    """A whole-sky DSS request makes the app's download time out; its status page is
    HTML and must be rendered as text in the dialog, without crashing."""
    _request_dss(d, "90")
    image, boxes, _ = d.wait_text(r"(?i)timeout|error", 300)
    texts = [b.text for b in boxes]
    raw = [t for t in texts if RAW_TAG.search(t)]
    if raw:
        raise UIError(f"DSS status shows raw HTML: {raw[:3]}")
    if not d.running(d.target.executable):
        raise UIError("the app exited while showing the DSS status")
    shown = d.save("dss-status", image)
    message = next((t for t in texts if re.search(r"(?i)timeout|error", t)), "")
    cancel = d.find(boxes, r"^Cancel$")
    if cancel:
        d.click(cancel[-1])
    return f"DSS status rendered as text: {message[:120]!r} (screenshot {shown})"


def check_varobs(d: Driver) -> str:
    # Menu items carry icons that OCR reads as a leading glyph ("* Variable stars...").
    d.menu("View", r"\bVariable stars\.\.\.$")
    deadline = d.clock() + 60
    while not d.running(d.target.varobs):
        if d.clock() > deadline:
            raise UIError(f"{d.target.varobs} did not start")
        d.sleep(1)
    image, _, title = d.wait_text(r"VarObs", 60)
    shown = d.save("varobs", image)
    d.press("cmd", "q")
    deadline = d.clock() + 20
    while d.running(d.target.varobs) and d.clock() < deadline:
        d.sleep(1)
    d.shell('/usr/bin/pkill -x "$1"; exit 0', d.target.varobs)
    return f"{d.target.varobs} running with window {title.text!r} (screenshot {shown})"


def run_checks(d: Driver, *, first_run: bool = True) -> list[Check]:
    """Answer every former manual question with an automated check.

    The app must already be running (the launch check started it). The first launch
    is completed through its assistant, the app is quit and relaunched with the command
    server opted in, then each check runs; a failing check does not stop the others.
    """
    marker = d.target.profile.parent / ".cartes-ui-started"
    d.shell('/bin/mkdir -p "$(/usr/bin/dirname "$1")"; /usr/bin/touch "$1"', str(marker))
    d.marker = marker
    checks = [_guard("ui.first_run", lambda: complete_first_run(d))] if first_run else []
    try:
        restart = quit_app(d, d.target.executable) + "; " + relaunch_with_server(d)
    except CartesError as error:
        failed = Check("ui.first_run", "fail", f"relaunch with the command server: {error}")
        checks = [c for c in checks if c.name != "ui.first_run"] + [failed]
        return checks + [Check(n, "fail", "app not drivable") for n in CHECK_NAMES[1:]]
    if checks and checks[0].result == "pass":
        checks[0] = Check("ui.first_run", "pass", f"{checks[0].detail}; {restart}")
    for name, check in (
        ("render.default_chart", check_default_chart),
        ("ephemeris.planets", check_planets),
        ("catalog.stars", check_stars),
        ("details.html", check_details),
        ("xplanet.planet_image", check_planet_pictures),
        ("telescope.indi_or_ascom_dialog", check_telescope),
        ("network.https_download", check_https_download),
        ("dss.html_dialog", check_dss_messages),
        ("launch.varobs", check_varobs),
    ):
        checks.append(_guard(name, lambda check=check: check(d)))  # type: ignore[misc]
    return checks


@contextmanager
def approving_gatekeeper(make: Callable[[], Driver]) -> Iterator[list[str]]:
    """While the block runs, click Open in the first-launch Gatekeeper dialog of a
    quarantined app (macOS asks once for an app downloaded from the internet)."""
    stop = threading.Event()
    clicks: list[str] = []

    def watch() -> None:
        driver = make()
        try:
            while not stop.is_set():
                try:
                    _, boxes = driver.read()
                except (CartesError, OSError):
                    stop.wait(2)
                    continue
                if driver.find(
                    boxes, r"downloaded from the Internet|Are you sure you want to open"
                ):
                    button = driver.find(boxes, r"^Open$")
                    if button:
                        driver.click(button[-1])
                        clicks.append("Open")
                stop.wait(2)
        finally:
            driver.close()

    thread = threading.Thread(target=watch, daemon=True)
    thread.start()
    try:
        yield clicks
    finally:
        stop.set()
        thread.join(30)
