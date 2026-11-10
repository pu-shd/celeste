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
header;19-character ASCII Gaia identifiers and binary BSC identifiers preserve
all original source-ID digits and HR numbers. Unknown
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


## Identifier lookup and constellation reference epochs (implementation in progress)

The first full-input conversion proved numerical records, but the new actual
lookup vectors exposed Catgen's binary-ID index-width behavior: the primary
search key width follows the stored8-byte QWord field, truncating a19-digit
Gaia identifier plus prefix. The pipeline now uses the existing text-ID format
with19 characters for Gaia. This preserves every digit and gives the search
index its complete width without changing Catgen or any recorded F1–F5 oracle.
BSC's short HR identifiers retain the binary format. A failing project regression
records the required format choice, and another full conversion/recomparison
passes all62793 records with unchanged numerical residuals.

The owned `cu_freestars.pas` adapter resolves the already-used HR keys to Gaia
source IDs or the selected BSC facts. The matching uses the BSC input privately
as research; the exported associations contain only existing HR keys and source
IDs, with no BSC observation outside the70 selected facts. All820 distinct
endpoints in the two retained connection files resolve through the actual native
reader and index after the text-ID correction. The connection files themselves
remain byte-for-byte. Additional named-star aliases are being measured; names
outside the compact default's selection must be reported as unavailable rather
than filled with unapproved observations.

Gaia observations retain epoch2016; BSC facts retain epoch2000. The adapter's
recorded year-offset vectors are10/26 years at2026 and34.75 for a legacy1991.25
fallback. Per-endpoint epoch fields and application callers still need wiring;
the data is not yet the installed default. No existing proper-motion model or
frozen scientific observations are changed. Native logs retain both the first
lookup failure and successful full820-identifier run.


The star-catalog work branch now follows the accepted product-version policy and
reserves1.0.0-rc.2 in the single canonical branding unit. The accepted main
version1.0.0-rc.1 and its evidence remain unchanged. The installed-default and
optional-download tasks remain open; this reservation does not claim acceptance.


## Pinned inputs and reproducible generation

The default inputs now live in `data/stars/default-inputs.json`. Every input
has an exact size and SHA-256; the Gaia CSV is the original62723-row query,
and `bright-facts.json` contains exactly the70 selected pre-Hipparcos BSC
factual records. The complete BSC research input is not included. The limited
facts notice describes this selection, attribution and owner-authorized use;
it does not assert a public-domain grant for the complete catalog or relicense
its arrangement, prose or other material. The installation provenance gate
must scope this finding to the selected input and its pinned generated files.

The identifier overlay contains2853 existing HR keys mapped to Gaia source IDs
or selected BSC HR identifiers. All820 distinct endpoints in the unchanged
IAU and default connection files resolve. Another31 optional named references
fall outside the compact input selection and are explicitly listed as
unavailable; no extra BSC observations are supplied for them. A fresh native
VM run verifies all2853 associations, three epoch vectors, five unknown-value
vectors and six malformed metadata rejection vectors.

`tools/data_pipeline/default_stars.py` validates all inputs before preparing
converter files. Its output recipe `data/stars/catalogs.json` records exactly
107 installed files:104 native catalog files, two credit/readme copies and
one identifier map. The104 native files were reproduced byte-for-byte using
the independently compiled c7 and1.0.0-rc.1 Catgen builds. Generated binary
catalog outputs are build artifacts and are not committed. The build wrapper
must generate them inside the isolated VM or ARM64 container before installation.
The verification step requires exact file sets, sizes, hashes, non-executable
regular files, every decoded observation, complete lookup checks and explicit
success summaries. Missing results, additional files or changed inputs fail.
The installer refuses to overwrite altered existing output.

These input and pipeline checks do not claim installed-default application
acceptance. Application wiring, data retirement and optional original Hipparcos
download/consent/conversion/rendering remain required before closing T10.8.


## Installed-default wiring and exact retirement (native acceptance pending)

The owned configuration adapter selects the generated Gaia primary and registers
the70-record supplement once, preserving an existing custom primary and an
explicit saved supplement disable. Existing catalog and chart units reference
the owned lookup/flag/epoch adapter; they add no product-name literals. Each
constellation endpoint stores its own source epoch, and drawing uses the separate
elapsed-year values. The original proper-motion function and both HR connection
files are unchanged. The mandatory native application driver checks configuration,
all segments in both connection files, exact decoded positions/epochs and named
HR lookup through the actual catalog component.

`data/stars/retired-inputs.json` records exact identities of60 retired files:
52 bundled XHIP catalog/index files, three observational XHIP merge/adjustment
inputs, two Tycho table inputs, two full constellation-converter research inputs
and the Hipparcos-derived coordinate-only default figure file. Converter source,
format descriptions and upstream credits remain. The original constellation
retirement oracle is frozen byte-for-byte; a new exact retirement layer requires
both remaining original HR files and the complete free replacement. Duplicate
retired payloads and stale installer/provenance entries fail the new check.
Existing ephemeris and DSS installation vectors remain byte-for-byte, with only
the explicit star replacement applied to their expected path calculations.

The installation manifest covers1181 exact files. Removing the53 shipped NC
star/coordinate data findings leaves133 unrelated unresolved findings visible;
no new pending finding or rehashed exception is allowed. The limited BSC finding
is restricted to the exact selected-facts hash and52 generated bright catalog
members; it is not added to either blanket source-code or data license allowlists.
The build must generate/verify/install107 outputs in the isolated VM/container;
the installer still requires every actual source file before copying anything.

The additional69 upstream paths have explicit before/after identities, issue117,
reason and provenance in config/nonbranding-upstream-allowlist.json. They are
reported separately from the same17 rebrand paths. The immutable upstream and
prebrand inventories, original PO files, frozenT12.6 notices and CHANGES.md are
unchanged. All new identity references still go through cu_branding.pas.

The full1.0.0-rc.2 build, rendering and old-catalog comparison are pending.
The optional consent/download/conversion flow is a following implementation;
this partial issue milestone does not claim T10.8 completion or release approval.

Optional original-source terms are now installed separately as pinned declarative
metadata by install_darwin.sh. This adds no optional observations or catalog to
the default data. The scientific feature path is explicitly recorded alongside
the existing17 rebrand paths; see optional-hipparcos.md for the data/code boundary,
metadata pin, native consent/conversion evidence and unchanged ScanCode policy.
