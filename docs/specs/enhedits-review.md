<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Independent clean-room specification review: enhedits

Reviewed 2026-11-08. **Static review: PASS — 12 checks passed, 0 failed.**
The specification is acceptable as a caller-derived specification and recording
plan. This result establishes neither runtime equivalence nor replacement acceptance.

This is the second, independent review session. Evidence was limited to
[the specification](enhedits.md), application LFM files and Pascal caller
declarations/uses in this worktree, and the public LCL documentation cited below.
No original edit-control implementation, component implementation, history, or
other checkout was read. No application was executed. The author's account of
their own evidence access is a provenance declaration, not independently proven
by this review.

| Check | Result | Evidence and assessment |
| --- | --- | --- |
| 1. Copied-expression screening | PASS | The spec contains identifiers and declarative values necessary to describe caller compatibility, with explanatory prose and recording vectors. No original implementation excerpts or distinctive implementation narrative were identified in the permitted evidence. Original-source comparison was deliberately excluded; this is not a certification that copying never occurred. |
| 2. Implementation-structure independence | PASS | No private field layout, setter/getter algorithm, parsing algorithm, ancestor choice, or original method organization is prescribed. Caller-side conversions and conditionals remain attributed to application policy. |
| 3. Class and instance coverage | PASS | Independently enumerated 147 instances: 83 `TFloatEdit`, 64 `TLongEdit`, across 15 application resources. All appear exactly once in the inventory's 73 rows. No additional instance was found in application resources outside component directories. |
| 4. Numeric resource accuracy | PASS | Automated comparison of every inventoried instance found no difference in class, declaration line, `Value`, `MinValue`, or `MaxValue`; omission was distinguished from an explicit value. |
| 5. Formatting and state accuracy | PASS | Every instance's explicit `Decimals`, `Digits`, `NumericType`, `MaxLength`, `ReadOnly`, and `Enabled` matched the tables, including omitted settings. `ntFixed` is recorded without inventing other enum members or formatting behavior. |
| 6. Events, tags, and declarations | PASS | All 147 instances have matching Pascal field declarations and unit imports; streamed handlers have caller declarations. All event table cells matched. All 67 explicit tags matched, with omitted tags also checked. Runtime `FWExit` assignment is separately documented. |
| 7. Remaining resource API coverage | PASS | The 27 distinct property paths found on the inventoried objects are covered by the surface table, resource tables, and standard-property inventory. Anchors, constraints, geometry, hint flags, and focus order are not silently discarded. This establishes the used surface, not the complete original API. |
| 8. Caller data-flow accuracy | PASS | Caller inspection supports numeric/text exchange, tag routing, fractional-degree handling, hemisphere signs, humidity/lapse-rate/GRS-drift conversions, changed simulation bounds, calendar raw-text comparisons, printing settings, and rotation conversion. Spin controls and import-only units do not expand the required custom API. |
| 9. Public LCL attribution | PASS | Linked LCL 4.8 pages support the reference descriptions of edits, change events, focus loss, key arguments, and editing completion. These are explicitly separated from unknown custom ancestry and event behavior; the application's actual LCL version is not inferred. |
| 10. Facts versus unconfirmed behavior | PASS | Resource settings and caller statements are static observations. Exact types, defaults, parsing, clamping, rounding, precision, and event sequences remain explicitly unconfirmed. Hints do not supply missing bounds, and application separator settings do not prove parser behavior. |
| 11. Recording and test specification | PASS | R01–R14 cover construction, RTTI, all resources, input paths, locale, ranges, formatting, state, event ordering, and caller interactions. Completion records and failure on missing output prevent silence from becoming success. Exploratory inputs are labeled separately from usage requirements. |
| 12. Acceptance and provenance boundaries | PASS | The spec disclaims completed runtime recording, replacement comparison, packaging, CI, and VM acceptance. Future containerized tests and platform priority are stated without claiming that a harness or Dockerfile already exists. |

Static comparison results were explicit: **147/147 resource instances matched,
0 inventory differences; 147/147 field/import/tag/event-declaration checks passed,
0 failures.** An initial inspection script error was corrected and the checks
rerun; unsuccessful attempts were not treated as passes. These are static review
checks, not executed component tests. No test harness, container, or implementation
was created because this task authorizes only this review document.

Acceptance gaps remain:

- **Original behavioral baseline:** R01–R14 have no recorded oracle results here.
  Obtain authorized opaque original artifacts and record exact outputs, errors,
  event sequences, and environment metadata before any equivalence comparison.
- **Custom API details:** exact property/event types, defaults, supported enum
  metadata, and custom ancestry remain unresolved. Caller assignment compatibility
  alone cannot establish these declarations.
- **Replacement integration:** form loading, event binding, caller compilation,
  numeric precision, and behavior against the baseline require separate tests.
  Static agreement with LFM text does not demonstrate successful streaming.
- **Delivery gates:** the future suite still needs its pinned Docker packaging,
  explicit results, lint/format/type gates, and applicable platform coverage.
  No local/CI runtime or macOS acceptance result is supplied by this review.
- **External provenance:** the spec reports that its linked plan was unavailable.
  Compliance with that unread plan, the author's access history, and any future
  replacement's provenance are outside this review's evidence.

Public references checked on the review date:
[TCustomEdit](https://lazarus-ccr.sourceforge.io/docs/lcl/stdctrls/tcustomedit.html),
[OnChange](https://lazarus-ccr.sourceforge.io/docs/lcl/stdctrls/tcustomedit.onchange.html),
[OnExit](https://lazarus-ccr.sourceforge.io/docs/lcl/controls/twincontrol.onexit.html),
[OnKeyDown](https://lazarus-ccr.sourceforge.io/docs/lcl/controls/twincontrol.onkeydown.html),
and [OnEditingDone](https://lazarus-ccr.sourceforge.io/docs/lcl/controls/tcontrol.oneditingdone.html).
