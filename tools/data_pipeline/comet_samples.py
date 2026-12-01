# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Convert pinned JPL orbit solutions to the application's comet import format."""

from __future__ import annotations

import hashlib
import json
import re
import string
from datetime import date, timedelta
from decimal import ROUND_FLOOR, Decimal
from pathlib import Path

SOURCE = Path("data/sources/jpl-ssd/comet-orbits.json")
OUTPUT = Path("tools/data/sample")
FIELDS = (
    "full_name",
    "pdes",
    "epoch",
    "tp",
    "q",
    "e",
    "w",
    "om",
    "i",
    "M1",
    "K1",
    "source",
    "first_obs",
    "last_obs",
)
BASE62 = string.digits + string.ascii_uppercase + string.ascii_lowercase
NUMBERED = re.compile(r"(\d{1,4})([PDI])(?:-([A-Z]{1,2}))?")
PROVISIONAL = re.compile(r"(\d{4}) ([A-Z])([A-Z]?)(\d{0,3})(?:-([A-Z0-9]{1,2}))?")
JD_2000 = Decimal("2451544.5")


def designation(name: str, provisional: str) -> str:
    permanent = NUMBERED.fullmatch(provisional)
    if permanent:
        number, kind, fragment = permanent.groups()
        return f"{int(number):04}{kind}{(fragment or '').lower():>7}"
    kind = name.split("/", 1)[0]
    match = PROVISIONAL.fullmatch(provisional)
    if not match or kind not in {"C", "P", "D", "X", "I"}:
        raise ValueError(f"invalid comet designation: {name}")
    year, month, asteroid_suffix, order, fragment = match.groups()
    if fragment and len(fragment) == 2:
        return (kind + provisional.replace(" ", "")).rjust(12)
    century, short_year = divmod(int(year), 100)
    tens, ones = divmod(int(order or 0), 10)
    prefix = f"    {kind}{BASE62[century]}{short_year:02}{month}{BASE62[tens]}{ones}"
    return prefix + (fragment.lower() if fragment else asteroid_suffix or "0")


def calendar_day(value: str) -> tuple[date, Decimal]:
    offset = Decimal(value) - JD_2000
    day = offset.to_integral_value(rounding=ROUND_FLOOR)
    return date(2000, 1, 1) + timedelta(days=int(day)), offset - day


def number(value: str | None, width: int, places: int, *, scale: str = "1") -> str:
    if value is None:
        return " " * width
    numeric = Decimal(value) * Decimal(scale)
    result = f"{numeric:{width}.{places}f}"
    if not numeric.is_finite() or len(result) != width:
        raise ValueError(f"numeric value outside comet import field: {value}")
    return result


def line(row: list[str | None]) -> tuple[str, str]:
    name, pdes, epoch, peri, q, e, arg, node, inc, mag, slope, source, _, observed = row
    if not all(isinstance(value, str) for value in (name, pdes, epoch, peri)):
        raise ValueError("unexpected missing JPL comet fields")
    assert name is not None and pdes is not None and epoch is not None and peri is not None
    name = name.strip()
    if source != "ORB" or not name.isascii() or not name.isprintable() or '"' in name:
        raise ValueError("unexpected comet data or source")
    identifier = designation(name, pdes)
    if len(identifier) != 12:
        raise ValueError(f"comet designation exceeds import width: {pdes}")
    day, fraction = calendar_day(peri)
    fraction = fraction.quantize(Decimal("0.0001"))
    if fraction == 1:
        day += timedelta(days=1)
        fraction = Decimal("0")
    time = f"{fraction:.4f}"[1:]
    epoch_day, _ = calendar_day(epoch)
    numeric = " ".join(
        (number(q, 9, 6), number(e, 9, 6), number(arg, 9, 4), number(node, 9, 4), number(inc, 9, 4))
    )
    result = (
        f"{identifier}  {day.year:04} {day.month:02} {day.day:02}{time} "
        f"{numeric}  {epoch_day.year:04}{epoch_day.month:02}{epoch_day.day:02}  "
        f"{number(mag, 4, 1)} {number(slope, 4, 1, scale='0.4')}  {name[:36]}\n"
    )
    return observed or epoch_day.isoformat(), result


def build(root: Path) -> dict[str, str]:
    raw = (root / SOURCE).read_bytes()
    proof = json.loads((root / SOURCE.parent / "snapshot.json").read_text())
    if hashlib.sha256(raw).hexdigest() != proof["selected_sha256"]:
        raise ValueError("JPL comet snapshot hash differs")
    snapshot = json.loads(raw)
    if tuple(snapshot["fields"]) != FIELDS or len(snapshot["data"]) != proof["selected_rows"]:
        raise ValueError("JPL comet snapshot layout differs")
    samples: dict[str, list[str]] = {"Cometsample.dat": [], "historical_comet.txt": []}
    ids = set()
    for observed, result in sorted((line(row) for row in snapshot["data"]), reverse=True):
        identifier = result[:12].strip()
        if identifier in ids:
            raise ValueError(f"duplicate comet designation: {identifier}")
        ids.add(identifier)
        name = "historical_comet.txt" if observed < "2000" else "Cometsample.dat"
        samples[name].append(result)
    return {name: "".join(rows) for name, rows in samples.items()}


if __name__ == "__main__":
    root = Path.cwd()
    for name, payload in build(root).items():
        (root / OUTPUT / name).write_bytes(payload.encode("ascii"))
