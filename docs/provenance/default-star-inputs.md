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
positional counterparts. These must not become BSC supplement rows. Remaining
70 candidates need the selected-facts manifest and native conversion evidence.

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
