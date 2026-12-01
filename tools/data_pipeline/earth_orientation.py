# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Select the USNO rapid solution and derive the application's Delta T table."""

from __future__ import annotations

import argparse
import hashlib
import json
from bisect import bisect_right
from datetime import date, timedelta
from decimal import Decimal
from pathlib import Path

OUTPUT = Path("tools/data/deltat")
SNAPSHOT = Path("data/sources/earth-orientation/snapshot.json")
MJD_EPOCH = date(1858, 11, 17)
NTP_EPOCH = date(1900, 1, 1)
TT_MINUS_TAI = Decimal("32.184")


def select_rapid_solution(source: bytes) -> bytes:
    # Keep the USNO rapid polar motion and UT1 fields. Later columns also carry
    # the separate IERS Earth Orientation Centre's final solution.
    return b"".join(
        line[:78] + b"\n"
        for line in source.splitlines()
        if len(line) >= 78 and line[16:17] in (b"I", b"P") and line[57:58] in (b"I", b"P")
    )


def ntp_day(value: str) -> date:
    days, remainder = divmod(int(value), 86400)
    if remainder:
        raise ValueError("leap-second epoch is not on a day boundary")
    return NTP_EPOCH + timedelta(days=days)


def derive_delta_t(eop: str, leap_seconds: str) -> str:
    offsets = []
    expiry = NTP_EPOCH
    for line in leap_seconds.splitlines():
        if line.startswith("#@"):
            expiry = ntp_day(line.split()[1])
        elif line and line[0].isdigit():
            epoch, offset_text, *_ = line.split()
            offsets.append((ntp_day(epoch), Decimal(offset_text)))
    dates = [day for day, _ in offsets]
    if not offsets or dates != sorted(set(dates)) or expiry <= dates[-1]:
        raise ValueError("invalid leap-second coverage")

    result: list[str] = []
    previous = None
    for line in eop.splitlines():
        if len(line) != 78:
            raise ValueError("unexpected USNO rapid record length")
        mjd = Decimal(line[7:15].strip())
        if mjd % 1 or (previous is not None and mjd != previous + 1):
            raise ValueError("USNO rapid records must contain consecutive UTC days")
        previous = mjd
        day = MJD_EPOCH + timedelta(days=int(mjd))
        x, y, dut1, sigma = (
            Decimal(line[start:end].strip())
            for start, end in ((18, 27), (37, 46), (58, 68), (68, 78))
        )
        if any(not val.is_finite() for val in (x, y, dut1, sigma)) or abs(dut1) >= 1 or sigma < 0:
            raise ValueError("invalid USNO rapid coordinates or UT1")
        if day < dates[0] or day >= expiry:
            continue
        if not result or day.day == 1 or day == expiry - timedelta(days=1):
            offset = offsets[bisect_right(dates, day) - 1][1]
            year = (
                Decimal(day.year)
                + Decimal(day.month - 1) / 12
                + Decimal(day.day - 1) / Decimal("365.25")
            )
            delta_t = offset + TT_MINUS_TAI - dut1
            result.append(f"{year:.4f}\t{delta_t:.4f}\t{sigma:.4f}\n")
    if len(result) < 2:
        raise ValueError("insufficient overlapping Earth orientation and leap-second data")
    return "".join(result)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, help="original USNO snapshot for optional renewal")
    args = parser.parse_args()
    snapshot = json.loads(SNAPSHOT.read_text())
    finals = OUTPUT / "finals.data"
    if args.source:
        raw = args.source.read_bytes()
        if hashlib.sha256(raw).hexdigest() != snapshot["source_sha256"]:
            raise ValueError("USNO original snapshot hash differs")
        selected = select_rapid_solution(raw)
    else:
        selected = finals.read_bytes()
    if (
        hashlib.sha256(selected).hexdigest() != snapshot["selected_sha256"]
        or selected.count(b"\n") != snapshot["selected_rows"]
    ):
        raise ValueError("USNO rapid solution hash differs")
    delta_t = derive_delta_t(selected.decode("ascii"), (OUTPUT / "leap-seconds.list").read_text())
    if args.source:
        finals.write_bytes(selected)
    (OUTPUT / "deltat.txt").write_text(delta_t, encoding="ascii")


if __name__ == "__main__":
    main()
