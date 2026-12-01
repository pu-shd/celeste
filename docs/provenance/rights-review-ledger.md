<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) evidence review: resolved and remaining findings

This ledger records documented grants, substitutions and retirements in the
source and installed-data inventories for [issue #109](https://github.com/pu-shd/celeste-archive/issues/109).
All three inventories are clear. A single file can appear in more than one
inventory. See the [Git history review](public-history-review.md) for
files that remain reachable from historical commits on GitHub.

| Inventory | Before | Remaining | Resolved or retired |
| --- | ---: | ---: | ---: |
| REUSE metadata exceptions | 501 | 0 | 501 |
| ScanCode review exceptions | 62 | 0 | 62 |
| Installed-data rights records | 133 | 0 | 133 |

The [machine-readable ledger](rights-review-ledger.json) lists every remaining
path, original hash, group and next action, plus every resolved path. CI tests
require exact agreement with all three live inventories. The 1181 installed
data identities in the starting `cb1bc9f` inventory account for 1122 current
files and 59 retired files. The ledger retains previous identities for the
39 replacements. CI reconstructs and checks the starting fingerprint.

## Established evidence

- [Reviewed offline docs](reviewed-offline-docs.md) replace the old wiki export
  with original release notes and a VarObs guide.

- [Optional satellite predictions](private-satellite-runtime.md) use private
  tools and TLE inputs. The QuickSat files and nonfree installer are retired.

- [Superseded tools](legacy-tool-retirement.md) leave the source tree with
  current alternatives for catalog imports, DSS images and observatory setup.

- [Catalog and SPICE build inputs](catalog-and-spice-build-grants.md) retain
  13 exact source files under their individual grants.

- [Legacy runtime archives](legacy-runtime-archives.md) give way to pinned
  source builds and explicit Windows runtime inputs.

- [Original build files](original-build-file-grants.md) retain the original
  author’s GPL grant for 32 source-only build, install and reference files.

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
  expansion. The subsequent [locale review](reviewed-locales.md) retires the
  eight unmatched LCL files and retains the verified Chinese widget resources.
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

## Installed data review

The strict installed-data inventory has zero unresolved records. The private
variable-alias loader replaces the last bundled table that lacked a grant.
[Observer-supplied aliases](private-variable-aliases.md)

## Candidate verification

The source review is complete. The [post-merge source checks](https://github.com/pu-shd/celeste-archive/actions/runs/46578436823)
passed on `cd4e813fe290`. The Apple Silicon `1.0.0-rc.7` provisional candidate
used the identical source tree at `dc7894d5a630`. Its eight corresponding-source
components, 70 installed legal files, 47 link maps and SPDX SBOM passed validation.
The strict macOS installation check verified 1,122 data files. All seven
native automated checks passed, including launch, launch with an existing
profile, and catalog rendering. The independent packaging lock records the
release component approvals.
