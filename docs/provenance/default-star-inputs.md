<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->

# Default-star input measurement (T10.8, in progress)

The new pipeline accepts only Gaia DR3 G-band observations and a separately
identified BSC5 V-band factual supplement. No Hipparcos/Tycho measurements enter
these inputs. This is input validation and measurement evidence; it does not yet
replace the installed default or implement the optional extended download.

The ESA TAP query selects the ten explicitly checked columns from
gaiadr3.gaia_source with phot_g_mean_mag <= 8 (MAXREC100000). The downloaded CSV
has62723 unique IDs, epoch2016 and906 position-only solutions with no proper
motion. Input SHA256:9fb0d6fcea35a71d2504411a9cbb6c5bdd37d09a7a7c097ce777e9796fe5c01b,
9290803 bytes. Gaia's published terms are CC BY-SA3.0IGO; retain the ESA/DPAC
credit and the license in the eventual generated catalog provenance.

The HEASARC query selects bsc5p where vmag <= 6.5, MAXREC10000. Its successful
binary VOTable contains8404 stellar rows; none of the14 documented nonstellar
HR objects passes this magnitude selection. Input SHA256:
5b500a6306d1c29b8743d99abb30148debe551931117aa9ca0514a393a9b6032,
3600395 bytes. The reader records any documented nonstellar exclusions,
validates units and preserves unknown motion. Malformed, truncated, overflowing,
empty, externally referenced or unsuccessful results fail closed.

All counterparts are compared at epoch2016. BSC FK5 J2000 proper motions are
converted from arcsec/year to mas/year and applied in the tangent plane; Gaia
positions retain their native epoch, including position-only solutions. A
30arcsec radius comfortably exceeds small FK5/ICRS frame differences. Unknown
motion cannot silently transport an observation to another epoch. Independently
running the tested pipeline reproduces73 BSC candidates without a G<=8
counterpart. Full, unrestricted Gaia cones for all114 candidates from the
stricter5arcsec exploratory threshold succeeded at the official AIP Gaia
archive. Three30arcsec candidates are existing variable stars: HR4800 (T UMa),
HR5880 (R CrB), HR5958 (T CrB), with Gaia G8.645515/8.835418/8.724516 and close
positional counterparts. These must not become BSC supplement rows. The remaining
70 candidates are the limited factual subset used in the native conversion below;
the selected-facts manifest and shipped-default wiring remain to be completed.

BSC5 is the1991 Hoffleit/Warren Yale compilation; NASA hosting does not confer a
public-domain grant. The USNO UBSC alternative explicitly incorporates
Hipparcos intermediate data and is unsuitable. The limited USNO navigation
chart and mixed-origin SAO catalog did not establish a complete, government
public-domain replacement. The owner's authorized fallback is only the missing
BSC5 factual rows, with attribution, provenance and NOTICES; the complete BSC
input is never shipped. No new license exception is introduced by these
measurement modules. The existing star-data release finding remains open until
T10.8's complete replacement and optional-download native gates pass.

Primary references: [ESA Gaia archive](https://gea.esac.esa.int/archive/),
[Gaia credit](https://www.cosmos.esa.int/web/gaia/credit),
[HEASARC BSC5P, units and nonstellar list](https://heasarc.gsfc.nasa.gov/W3Browse/all/bsc5p.html),
[AIP Gaia partnership](https://www.aip.de/en/research/projects/gaia/),
[AIP Gaia DR3 source schema](https://gaia.aip.de/metadata/gaiadr3/gaia_source/),
[UBSC primary paper](https://arxiv.org/abs/2204.09080).


## Native format and full-input conversion evidence

The separate Gaia and bright-star Catgen projects retain source epochs2016
and2000, and distinguish mG from mV. Catgen short names fit its four-byte
header; ID format1 preserves64-bit Gaia source IDs and HR numbers. Unknown
motion/parallax/photometry is explicitly flagged; negative measured Gaia
parallaxes remain measured values. The full BSC input is research-only.

Using the accepted4.3-5056-c7 macOS ARM64 Catgen in an isolated golden-derived
VM, the actual native gcatunit reader consumed all62723 Gaia records and all70
selected BSC records. `tests/data/free-star-native-recorded.json` records the
counts and maximum residuals. It contains no Hipparcos/Tycho observations.
The owned Pascal reader is `tests/data/free-star-reader.pas`; the strict
Python evidence parser rejects silent, incomplete, duplicate, malformed,
non-finite, wrong-ID and wrong-value output.

The on-disk position field is not a double: pu_catgen writes
`round(angle*3600000)` and gcatunit divides by3600000. The format therefore
has integer milliarcsecond coordinates. The checker computes these exact
expected integers from the nine-decimal input and compares decoded positions
with the unchanged1e-8degree encoded-coordinate tolerance. Separately it
requires the original-input residual to remain within half a milliarcsecond
plus the bounded ASCII rounding error. A recorded real-star regression
rejects an adjacent encoded integer. Native maximum encoded-coordinate
error was4.62e-13degree; maximum original-position error was1.394e-7degree.
Magnitudes use millimagnitude integers (maximum observed residual0.0005mag),
and motion/parallax use the format's high-precision float fields. These are
format checks for this new pipeline; no existing oracle, gate or tolerance
was changed. The failed first full-input check is retained in the execution
log, followed by the recorded integer-format regression and successful run.

This proves conversion only. The installed default, original-data retirement,
constellation references, fixed old-catalog comparison, optional consented
download/conversion, and complete native application rendering remain open.
