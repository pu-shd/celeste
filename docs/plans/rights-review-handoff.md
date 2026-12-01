# [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) rights review evidence pass — 2026-11-11

This pass establishes existing grants and reviews the installed-data inventory.
It reduces the unresolved findings but does not complete [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109). Both application
and base-data `license_review` entries remain open. Release clearance still
fails. No signing, notarization, verification, publication or release ran.

| Inventory | Before | Remaining | Resolved |
| --- | ---: | ---: | ---: |
| REUSE exceptions | 501 | 469 | 32 |
| ScanCode exceptions | 62 | 20 | 42 |
| Installed-data rights records | 133 | 109 | 24 |

These counts overlap. All 1181 installed data identities, including their
paths, hashes and sizes, are unchanged. Application implementation and the
approved artwork are unchanged.

The source [review ledger](https://github.com/pu-shd/celeste/blob/main/docs/provenance/rights-review-ledger.md)
explains the decisions. Its adjacent JSON lists every resolved and pending
path, original hash, group and next action. Tests require complete agreement
with the live REUSE, ScanCode and data inventories.

## Established evidence

Twenty-one LCL translations match the original licensed Lazarus 1.0.14 files;
the original LGPL version 2 text and linking exception are retained. Exact
English resource provenance, the complete X.org color-table grant and the
xplanet license document's express copying permission resolve three further
installed-data records. These are narrowly scoped, hash-bound decisions.

Other resolved findings use the existing libsql GPL election, original
component grants, complete WebM copyright and patent terms, explicit inline
tool grants and the express copying permission for three license texts.
Original notices remain. General compatibility allowlists were not expanded.
Unmatched translations and adjacent unlicensed data receive no inferred grant.

## Accepted code and validation

- Source PR [59](https://github.com/pu-shd/celeste-archive/pull/59), merged as
  `f7f41543fa96ce95d0ac373141f5afc4d804072a`.
- All four source jobs passed on the
  [reviewed head](https://github.com/pu-shd/celeste-archive/actions/runs/43124387475)
  and [merged main](https://github.com/pu-shd/celeste-archive/actions/runs/43125938470).
  Source suite: 495 tests, zero skipped. REUSE: 3685 files, 469 exceptions,
  zero errors. Fresh ScanCode: 1071 files, 315 raw findings, 295 documented
  interpretations, 20 exceptions, zero errors. Neither scan approves release.
- Packaging PR [60](https://github.com/pu-shd/celeste-archive/pull/60) pins that
  source while retaining both open reviews. Packaging suite: 718 tests,
  zero skipped; lint, types and schema checks pass. Final review and integration
  receipts are linked in [PR60 checks](https://github.com/pu-shd/celeste-archive/pull/60/checks)
  and the [#49 evidence update](https://github.com/pu-shd/celeste-archive/issues/109).
  Earlier reviewed heads passed both jobs in
  [43130795589](https://github.com/pu-shd/celeste-archive/actions/runs/43130795589) and
  [43131906711](https://github.com/pu-shd/celeste-archive/actions/runs/43131906711).
- The normal full macOS ARM64 VM build uses packaging snapshot
  `f17d7868bbff175dff56cfad9f1647fb5eacfb8f`. The later native harness
  fix at `b96fea0ac2baf0da9a5912aec163f2ffbd42e264` rotates prior driver output
  before a retry. The source archive accurately retains the build snapshot.
  Build recipes and application code did not change with the harness fixes.

The full VM build, all seven automated native checks and independent artifact
proof pass. The proof validates 47 ARM64 link maps with no forbidden units,
1329 SPDX files and 13 packages, nine corresponding-source components, all
1181 physical data-file hashes and nine owned artwork/provenance files.
It verifies 60 native icon representations, including 48 PNG decodes and
12 ARGB geometry checks; all four newly retained license texts are complete.
`NOTICES.txt` and `CHANGES.md` remain byte-identical to the accepted rc.6
icon candidate. The original icon and consolidation candidates remain intact.

Evidence root: `work/catoastro-execution/rights49/` in the packaging checkout.

| Evidence | Relative path under the evidence root |
| --- | --- |
| Candidate | `sign/1.0.0-rc.6/arm64/candidate/Celeste` |
| VM build log | `sign/1.0.0-rc.6/arm64/logs/build.log` |
| Native report | `sign/1.0.0-rc.6/arm64/reports/native-candidate.json` |
| State | `state/1.0.0-rc.6/arm64/state.json` |
| Independent proof | `rights49-candidate-proof.json` |

The state contains only `prepared` and `built`. Manual tests and the `tested`
release stage were not marked complete. Local scan, negative-clearance,
failing-first and retry receipts are in `work/catoastro-execution/T13.4-49/`.

| Artifact | SHA256 |
| --- | --- |
| Corresponding source | `ada72ba7363c586f222211d5524c062b9f0b198229453ab8aea4583c2674d392` |
| SPDX SBOM | `d8ef17c5784af78e84a56dd4d3341bb89de9a340e636b520098a2502a5e7ca4d` |
| Native report | `b82e6908794ae91fa1e9260e8391f1146ef614941753f993206d7aaa834461ce` |
| Icon manifest | `1db85d019f7a87cfdc6b698663b7c07054e1c2851ca5bbd2bdcb074f66832e9e` |

Native retries exposed a log-append bug and incomplete render profiles. The
strict parser rejected duplicate driver summaries; prior output is now rotated
and retained. Both render profiles now use the recognized `main.version` key.
The stars-on render also stalled during shutdown: guest sampling showed
catalog-updater download processing. The application queues that updater for
first-use setup when the observatory timezone is empty. Correcting the version
key alone did not resolve it; specifying `observatory.ObsTZ=Etc/UTC` did.
Failing-first regressions cover repeated driver runs and both profile fields.
The accepted validation harness is `f2258245e09a443193bf78bd302146b8afa825dc`.
Attempt five passed all seven automated native checks. Parsers, comparisons and
timeouts remain unchanged. All four failed attempts, the guest sample and
trace remain in the ignored evidence directory. No application code changed.

The real clearance function is tested to reject the two open review entries.
The installed-data gate was also run with `--require-approved`; it failed
explicitly on the 109 unresolved records, as required.

## Remaining decisions

| Installed-data group | Pending files | Next action |
| --- | ---: | --- |
| Languages | 29 | Establish grants for 21 SkyChart translations and eight unmatched LCL files, or decide supported-language replacements/removals. |
| Constellation data | 24 | Establish original grants and conversion provenance, or review replacements. |
| Planet symbols/configuration | 13 | Establish ten image and three configuration grants, or approve replacements. Approved planet textures remain accepted. |
| Samples | 9 | Establish every contributing input, or replace deliberately. Current USGS matches cover only 50 of 156 historical identifiers. |
| Star sprites | 8 | Establish original bitmap grants or independently author and visually review replacements. |
| Common names/aliases | 8 | Establish compilation/translation grants and conversions, or replace. |
| Scripts | 6 | Establish author/package grants or replace with reviewed equivalents. |
| Theme assets | 4 | Establish bitmap/cursor grants or independently author replacements. Approved app icons remain accepted. |
| Time/ephemeris | 5 | Establish dataset-specific terms and modified-kernel provenance for three time files, DE440 and the Sun SPK. |
| INDI/horizon configuration | 3 | Establish original grants or independently author equivalents. |

The 20 ScanCode records also retain source artwork, an original MAL document,
a separately credited timezone unit, WCSTools origins/derived terms and Qt
example-client files. The 469 REUSE exceptions include source-only catalog
inputs, tooling and documentation. Full corresponding-source distribution
needs those findings resolved too. The ledger gives exact paths and actions.

Permission requests remain owner-sent drafts. No third party was contacted.
Replacement or removal needs explicit language, visual, functional or
scientific decisions; none was silently performed. Approve each future record
only with its original grant or reviewed replacement provenance, then rerun
source gates, pin the reviewed source and repeat VM/native acceptance. Close
[Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) only when both actual clearance reviews can be approved with evidence.

[Cartes #47](https://github.com/pu-shd/celeste-archive/issues/107) still requires attaching the validated SBOM to a release. No release
exists, and creating one was not authorized. [Cartes #50](https://github.com/pu-shd/celeste-archive/issues/110) remains the owner's release
stages. The earlier deploy-key retirement and private repository consolidation
remain complete; they do not grant redistribution rights.
