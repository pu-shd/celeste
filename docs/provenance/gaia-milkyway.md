<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Gaia DR3 Milky Way regeneration (T10.4)

No PP3, Axel Mellinger, Mourao or old Milky Way contour values are used.
The prior file identities are frozen in tests/data/milkyway-before.json; all
obsolete photographic/outline inputs and converters are removed. Seven new
assets are generated solely from the recorded Gaia DR3 count table and public
HEALPix geometry. The application's binary reader is unchanged.

## Reproducible input

The public ARI Gaia TAP service completed the query recorded in
 data/gaia-density-input.json on2026-11-09, from09:27:49to09:36:53UTC.
The table is gaiadr3.gaia_source_lite. Integer source_id/2^47 identifies the
order-6 nested HEALPix cell. No magnitude or sky-position cut was made in the
query. The archived CSV contains exactly49,152unique cells covering0..49151,
all positive, summing to the DR3 release's1,811,709,771sources. Its SHA256 is
27fb7f146d2be9571ef9090edd8e61cc4a1ab1bdb475a67395bcff39698b05da.
MAXREC50000exceeds the complete cell count. No overflow/truncation is accepted.
The raw table is committed as a reproducibility input; an ephemeral TAP result
URL is supplementary evidence, never the only copy. ESA's anonymous default
60second execution limit aborted an earlier equivalent query; no data from
that failed query were substituted.

Primary data and terms: https://www.cosmos.esa.int/web/gaia/data-release-3
https://gea.esac.esa.int/archive/documentation/GDR3/Miscellaneous/sec_credit_and_citation_instructions/
Mirror documentation: https://gaia.ari.uni-heidelberg.de/tap.html
HEALPix geometry: Gorski et al.2005, https://arxiv.org/abs/astro-ph/0409513.
The generator implements public geometric equations; it imports no third-party
HEALPix implementation or photographic expressions.

## Conversion

Run `.venv/bin/python -m tools.data_pipeline.gaia_density` to check byte-exact
regeneration, or append `--write` to replace the seven declared output assets.
All inputs/paths are validated before writes. The generator uses only Python's
standard library, has bounded input/pixel sizes and rejects missing, duplicate,
negative, out-of-range, truncated or inconsistent cells.

Centers within20degrees of the Galactic plane and at least10000sources per
cell produce16,635display dots. Intensity is logarithmic and clamped to3..84;
0.6degree dots deliberately overlap slightly for display. This is an observed
source-density visualization, not a calibrated diffuse-light/photographic map.
At10000,20000,40000,80000and160000counts per equal-area cell, shared edges are
cancelled and closed boundaries traced, preserving holes and islands. The result
has139loops/6137records. All coordinates are ICRS/J2000. Vertices are quantized
to1e-9degrees before topology operations, then to the existing format's1mas.

The generator writes new1251byte CDCLINE1headers and9byte little-endian records:
unsigned RA milliarcseconds, unsigned (Dec+90)milliarcseconds, and one line-operation
byte (0start,2vertex,1end). Both fill/line styles retain their existing names and
installer paths. Header fields use the documented existing reader layout; old
header bytes are not copied. The native FPC harness reads every generated record
through the application's actual gcatunit on Linux ARM64 and in the macOS VM,
checking both headers, bounds, exact loop closure, record/loop counts and EOF.
Missing native output or a count mismatch fails the mandatory build checks.

## Credit and output license

Credit: ESA/Gaia/DPAC. Gaia is the European Space Agency mission; the Gaia Data
Processing and Analysis Consortium processed its data, supported by national
institutions participating in the Gaia Multilateral Agreement. Original count
data retain the recorded ESA/Gaia data-use terms, requiring that credit. New
visualization adaptations are distributed under CC-BY-SA-3.0-IGO, with credit,
license link and description of the changes in the installed catalog readme
and NOTICES.txt. The complete license, raw counts, query and generator are in
corresponding source. No owner permission request or third-party contact occurred.

Acceptance still requires complete fork CI, packaging CI and a full provisional
VM build/native/map pass. No owner manual tests or release stages are claimed.

## Build-guest Python compatibility

The build guest's bootstrap interpreter is Python3.9.6, while development/CI
uses the locked Python3.13environment. A recorded Python3.9venv run initially
failed on zip(strict=True), a newer API. The generator now walks each validated
four-corner cell by index. Re-running the entire frozen regeneration under
Python3.9.6 passes with all seven exact output hashes unchanged. The mandatory
VM harness invokes the same guest interpreter; no dependency installation or
upstream application code executes in the operator account.
