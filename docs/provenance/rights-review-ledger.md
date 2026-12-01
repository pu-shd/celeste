<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# [Cartes #49](https://github.com/pu-shd/navceleste/issues/109) evidence review: resolved and remaining findings

This pass covers existing positive evidence and the installed-data inventory.
It establishes rights where the actual original grant or exact licensed source
can be demonstrated. It does not approve all application/data rights, replace
scientific inputs, remove languages/features, alter approved imagery or perform
any release stage. [Cartes #49](https://github.com/pu-shd/navceleste/issues/109) and both corresponding packaging review entries remain
open. Counts overlap and are not independent legal problems.

| Inventory | Before | Remaining | Resolved or retired |
| --- | ---: | ---: | ---: |
| REUSE metadata exceptions | 501 | 194 | 307 |
| ScanCode review exceptions | 62 | 5 | 57 |
| Installed-data rights records | 133 | 67 | 66 |

The [machine-readable ledger](rights-review-ledger.json) lists every remaining
path, original hash, group and next action, plus every resolved path. CI tests
require exact agreement with all three live inventories. The 1181 installed
data identities in the starting `cb1bc9f` inventory account for 1152 current
files and 29 retired files. The ledger retains previous identities for the
twelve replacements. CI reconstructs and checks the starting fingerprint.

## Established evidence

- [Theme fallbacks](theme-fallbacks.md): native graphics and the platform
  crosshair replace three legacy assets. The current icon index comes from
  the 136 established mappings and the installed Breeze artwork is preserved.
- [Reviewed locales](reviewed-locales.md): retain 19 reviewed application
  locales, restore the verified Lazarus Simplified Chinese widgets, and remove
  legacy translation files with unresolved terms. The existing English fallback
  covers settings for retired locales.
- [Star atlases](star-atlases.md): original, reproducible bitmaps replace all
  eight legacy presets and both copies of the default fallback.
- [Legacy catalog sources](legacy-catalog-source-retirement.md): removed 174
  superseded inputs and tools outside the corresponding source for the
  installed catalogs. CatGen still builds user-provided catalogs.
- [Original companion artwork](original-companion-artwork.md): the CatGen
  and VarObs SVGs name Mattia Verga and carry the explicit CC BY 4.0 grant.
- [Superseded source](retired-unlicensed-sources.md): retired the old Gaia
  converters, contributed Qt client example and unused WCSTools files from
  the release source tree. Their existing alternatives remain available.
- [IERS leap-second table](leap-seconds.md): the publisher's public-domain
  snapshot replaces the expired bundled file. The 28 numerical records match.
  Both application readers now handle the publisher's space-separated rows.
- [Historical LCL translations](lcl-translations.md): 21 exact matches to
  official Lazarus 1.0.14, including three renamed copies. Full original
  directory grant, LGPL version 2 and linking exception are retained. The
  data gate accepts only those exact records, without a general allowlist
  expansion. Eight other LCL files did not match the ten checked releases,
  including after line-ending/encoding comparisons; they remain pending.
- [English resources](english-resource-grants.md): the program's 1576 English
  resource strings establish the base template and English locale's provenance.
  Other translators are not approved by association. No overlay output changes.
- [X.org color table](xorg-rgb.md): all 752 existing RGB/name records occur in
  the original publisher's licensed table. Its complete grant and both exact
  source tables are retained. Installed colors and names do not change.
- [xplanet license document](xplanet-license-document.md): its own express
  verbatim-copy permission resolves this dataset record.
- [Component findings](component-finding-review.md): 37 exact findings resolve
  against the existing libsql election, component package declarations and
  original operative notices. Raw scanner output remains available.
- [Three license texts](license-documents.md): their document-copying permission
  is kept distinct from program-license compatibility. The compiled-code
  allowlist is unchanged.
- [WebM terms](webm-grant.md): Google's original copyright and additional patent
  grant, with the FSF's explicit compatibility assessment, resolve the exact
  WebP loader finding. Full terms are retained, including patent termination.
- [Tooling metadata](inline-tool-grants.md): nine original explicit MIT/GPL
  grants receive SPDX sidecars without changing source or licensing outputs.
- The libsql quickstart document's stale MAL metadata now reflects the existing
  owner-authorized section 9a GPL package election. MAL expressly covers package
  documentation. The original document hash, author credit, original MAL text
  and election evidence remain recorded in `libsql-documentation-election.json`.

## Installed data still needing a decision or established grant

| Group | Pending files | What is missing |
| --- | ---: | --- |
| Constellations | 24 | Original grants and conversion provenance for line/boundary/label tables and translations; citations and official names alone do not settle the full files. |
| Planet symbols/configuration | 13 | Ten symbol images and three configuration files need original grants or reviewed replacements. Already approved planet textures are not reopened. |
| Samples | 9 | Establish every contributing input, or replace the sample deliberately. Current USGS lookup confirms 50 of 156 location identifiers, insufficient to approve the entire historical U.S. sample. |
| Common names and aliases | 8 | Original language/compilation grants and conversion provenance, or replacements. |
| Scripts | 6 | Original author/package grants or functionally equivalent replacements. |
| Time/ephemeris data | 4 | Dataset-specific numerical-data terms and modified-kernel attribution, covering two time files, one legacy DE440 file and the Sun SPK. |
| INDI/horizon configuration | 3 | Original asset grants or independently authored equivalents. |

The exact paths and identities are in the ledger. Source-only inventories also
contain catalog tools/inputs, examples, documentation and original assets not
installed in the app. They still need review before distributing the full
source archive. Five ScanCode records remain across the retained MAL document,
a separately credited timezone unit, and WCSTools files with unresolved
original or derived-code terms.

No third party was contacted. Cases requiring permission need an owner-sent
request. Replacement/removal choices should identify the intended language,
visual or scientific behavior before implementation and retain the existing
native/scientific tests. Clean-room replacements must follow the established
separate specification and review process. No broad license exception, guessed
grant, original copyright removal or release approval is part of this pass.
