<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# VO and SAMP baseline vectors (T2.1)

These tests exercise the current application readers before replacing the
no-fee destructor.de XML parser. No application/parser behavior changes are
included in this workstream.

## VOTable inputs and provenance

The VizieR fixture is a published recorded response from astroquery's regression
suite, pinned to commit `74b6cd23de2f3931498a650ff81b97bcf2818b82`.
It has 16 fields and 14 rows. The complete BSD-3-Clause notice is retained in
`tests/vo-samp/ASTROQUERY-LICENSE.rst`; original catalogue references remain in
the XML. The scope is the regression fixture as distributed by astroquery.

The Gaia TAP fixture was retrieved from GAVO's public Gaia DR3 service: four
fields and one row. Its response explicitly points to ESA's published data-use
conditions. Credit: ESA/Gaia/DPAC. The named data-use permission and source link
are preserved under LICENSES; the conditions apply to the data separately from
application code. The official source requests Gaia mission and DR3 paper
citations for scientific publications.

[Exact source URLs, commit and SHA-256](vo-samp-fixtures.json) identify both
inputs. `expected-votable.json` records every column and cell independently
from the XML using a standard XML reader. The tests call the real
TVO_TableData.LoadData implementation and compare all returned columns/rows.
Missing columns, rows, callbacks, or malformed reports fail explicitly.

Live retrieval evidence is retained in the ignored execution workspace:
Strasbourg/Tokyo VizieR requests timed out; Harvard returned unavailable/backend
errors for Gaia; ESA TAP returned 503. GAVO TAP and the pinned published VizieR
fixture succeeded. Tests use recorded bytes, so external service availability
does not control the parser regression result.

## SAMP messages and transport boundary

Five newly authored XML-RPC notifications exercise coordinate pointing, FITS
image loading, VOTable loading, row highlighting and row-list selection. They
include escaped XML content, URL query strings and arrays.

The real cu_sampclient source is copied unchanged into the ignored test build
area and compiled against an explicit cu_sampserver transport double. That
class delivers the recorded memory streams to the client's registered real
notification callback. It creates no socket, thread, hub profile or credentials;
its public test marker ensures the production daemon cannot silently substitute
for it. The test exercises real parser state, notification routing and the LCL
asynchronous callbacks, asserting every returned argument. It does not claim to
be an HTTP server integration test.

Linux AArch64 compile CI runs the suite under Xvfb after all three programs
compile. The normal macOS make target runs it in the throwaway build VM. Every
successful run writes and reparses an explicit JSON report and prints the
CATOASTRO_VO_SAMP_TEST result/count marker. No test binary or report is installed
in the candidate app. Run evidence will be linked from the task issue and PR
before merge.

The same focused workstream provides fixtures and the harness. The parser port
is a separate task (T2.2) and must pass these same tests.

References:
[astroquery fixture](https://github.com/astropy/astroquery/blob/74b6cd23de2f3931498a650ff81b97bcf2818b82/astroquery/vizier/tests/data/afgl2591_iram.xml),
[astroquery BSD notice](https://github.com/astropy/astroquery/blob/74b6cd23de2f3931498a650ff81b97bcf2818b82/LICENSE.rst),
[Gaia DR3 credit and data-use conditions](https://gea.esac.esa.int/archive/documentation/GDR3/Miscellaneous/sec_credit_and_citation_instructions/),
[SAMP 1.3 standard](https://www.ivoa.net/documents/SAMP/20120411/REC-SAMP-1.3-20120411.html).
