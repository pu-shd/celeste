<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Earth orientation and Delta T samples

The installer uses the US Naval Observatory Earth Orientation Department's
daily rapid solution. NASA's CDDIS collection `C1708906874-CDDIS` identifies
the source department, covers its daily Earth orientation products, and
specifies U.S. government-works terms. The
[snapshot manifest](../../data/sources/earth-orientation/snapshot.json)
records the November 30, 2026 download and the hashes of both the original
response and the selected data. [NASA's dataset license record](https://data.nasa.gov/dataset/earth-orientation-parameters-eop-products-from-the-international-earth-rotation-and-refere)
[USNO daily products and formats](https://maia.usno.navy.mil/products/daily.htm)

NavCeleste retains the USNO rapid polar motion and UT1 fields for 20,063
consecutive dates beginning January 2, 1973. The subset preserves the original
fixed columns consumed by the app. It excludes the separate Bulletin B
solution appended by the IERS Earth Orientation Centre and the blank tail.

The converter derives 655 Delta T samples during the interval covered by the
approved IERS leap-second table. It computes `TT − UT1` as
`TAI − UTC + 32.184 s − (UT1 − UTC)`, using the USNO's UT1 uncertainty.
It samples month starts and includes the beginning and end of the overlap.
Outside the sample dates the app uses its existing Delta T model. That
includes dates before 1973, where the previous installer supplied historical
estimates. Private profiles can still use the existing update and file paths.

From the repository root, `python -m tools.data_pipeline.earth_orientation`
regenerates Delta T from the reviewed USNO subset and IERS leap-second file.
Pass `--source` with the exact pinned USNO download to regenerate both files.
