<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# JPL comet samples

NASA/JPL Solar System Dynamics publishes its data in the public domain and
requests a source citation and identification of modifications. This review
covers the JPL Small-Body Database records tagged `ORB`, which the API defines
as the JPL orbit file. The [snapshot manifest](../../data/sources/jpl-ssd/snapshot.json)
records the November 30, 2026 query, original response hash, selected subset
hash and counts. [JPL data reuse terms](https://ssd.jpl.nasa.gov/faq.html)
[JPL source markers and query fields](https://ssd-api.jpl.nasa.gov/doc/sbdb_query.html)

NavCeleste selects the 2,252 `ORB` records and formats them into the existing
comet import columns. The converter assigns 433 records dated before 2000
to the historical data file and 1,819 to the startup sample. It uses the last
observation date for this split, with the orbit epoch as the fallback when the
observation date is absent. It converts the time of perihelion to a calendar
date with fractional day and records the epoch at the date resolution the
existing importer supports. It maps JPL's `M1` and `K1` to the application's
total-magnitude formula by dividing the slope by 2.5. Rows without photometry
retain the importer's existing defaults. Standard designations use the packed
comet columns, and two-character suffixes use full keys to prevent collisions.
[JPL magnitude definitions](https://ssd.jpl.nasa.gov/horizons/manual.html)
[MPC packed designation format](https://docs.minorplanetcenter.net/mpc-ops-docs/designations/packed-designations/)

The application uses the same importer as before for these records and for
user-supplied orbit updates. Regenerate the samples with
`python -m tools.data_pipeline.comet_samples` from the repository root.
