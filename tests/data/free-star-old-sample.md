<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Fixed old-catalog comparison, recorded before observation

The JSON fixes24 HR identifiers:12 deterministic Gaia entries spanning the
identifier map and12 named bright supplement entries, including Polaris,
Sirius, Arcturus, Vega and Aldebaran. Compare against the last packaging baseline
1.0.0-rc.1, inside the VM only. Never export the old catalog or its raw rows.

Resolve every identifier in both catalogs. Retain exact new source identifiers;
propagate both positions to epoch2000 with measured proper motion, accounting
for cos(declination). Require separation at most5 arcseconds. This is an
independent catalog sanity comparison, in addition to the much tighter exact
source/native encoding checks. BSC positions are rounded to four decimal degrees
and Gaia reference positions are epoch2016; raw-coordinate equality is invalid.

For BSC V versus legacy V require magnitude difference at most1.5, allowing
catalog epochs and known variability (including eclipsing/variable bright
stars). Gaia G and legacy V are different passbands: record their difference as
G-minus-V, with a3-magnitude sanity bound, and do not claim V photometric
agreement. Explain observed differences and publish only aggregate maxima and
per-identifier pass status. Never adjust these bounds after seeing results;
an outlier requires investigation and an explicit recorded disposition.
