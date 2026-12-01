<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# IERS leap-second table

The IERS Earth Orientation Centre publishes `leap-seconds.list` with an
explicit public-domain notice. This review covers the 5,065-byte snapshot
retrieved on 2026-11-30 from the publisher's HTTPS endpoint. The complete
file, including the public-domain notice and IERS integrity line, is stored
verbatim under `tools/data/deltat/leap-seconds.list`. The existing installer
copies those bytes to `data/deltat/leap-seconds.list`.

- Official source: https://hpiers.obspm.fr/iers/bul/bulc/ntp/leap-seconds.list
- SHA-256: `db5a895f16853b03bfc865e8d68f9fc8710ef1740e3400c701cd46a5bbbc3433`
- Previous bundled SHA-256: `67ddcb6d5cbb5e63c1eeba3916c60016289c14f3ad4a0d7313fab1964bfcd2cf`
- Expiration: 28 June 2027 (NTP timestamp `4023129600`). The previous file
  expired on 28 June 2024.

All 28 timestamp and TAI−UTC pairs match the previous bundled table in order.
Both readers now recognize the space-separated IERS rows and continue to
support tab-separated rows. The isolated Pascal regression executes the actual
main window and tray reader routines against both forms and checks every row
and the expiration timestamp. Run it with `uv run --frozen python -m
tools.testing.leap_seconds` with Free Pascal available on `PATH`.

`LicenseRef-IERS-Leap-Seconds-Public-Domain` records the wording of the file's
notice. Installed-data approval is tied to this path and SHA-256. A new
snapshot needs a fresh recorded hash and a check of the publisher's notice.
