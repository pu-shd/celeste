<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Independent mrecsort specification review

Date: 2026-11-08  
Specification: `docs/specs/mrecsort.md`  
Local source baseline: `2f605438a1c7502c9c68f728e80e25cba0ad7292`

**Result: PASS for the clean-room specification content boundary.** No copied
source expression, pseudocode, or sorting implementation structure was found.
No required specification revisions were identified. This result does not
certify runtime compatibility or completion of the recording/build gates.

## Scope and method

This is an independent source-access review of the specification against the
original component and its catgen callers in this worktree. The complete
`mwFixedRecSort.pas`, `mwCompFrom.pas`, and package unit `mrecsort.pas` were read.
The catgen entry point and relevant portions of `pu_catgen.pas` were inspected,
including the comparison callbacks, active and conditional legacy sort calls,
project loading, catalog construction, index construction, and file handling.
The catalog header definitions and region data in `gcatunit.pas` and
`skylibcat.pas` were also consulted to assess the factual-format material.

The supplied AGENTS instructions apply; no additional AGENTS.md was found in
the worktree. Review checks below are explicit static checks. No application,
component, build, executable test suite, container, or workflow was run. Only
this review document was written; the specification and application source
were not edited. No other checkout, prohibited sensitive material, or external
service was accessed.

## Static review checks

| Check | Result | Finding |
| --- | --- | --- |
| Copied executable expression or pseudocode | PASS | The specification describes contracts and outcomes in prose and tables. It contains no translated procedure bodies or executable reconstruction of the component. |
| Internal sorting structure | PASS | It does not disclose or prescribe the original sorting algorithm, internal class organization, buffer calculations, intermediate partition strategy, or merge procedure. |
| API actually used | PASS | The constructor, stability property, synchronous sort entry point, callback contract, release operation, and two comparison helpers correspond to the inspected caller surface. The conditional legacy index path is separately identified. |
| Numerical layouts and fixture data | PASS | Record offsets, integer widths, units, header fields, padding, hex vectors, and project settings are factual interoperability data or declarative inputs. They do not reconstruct the sorting implementation. |
| Observable file and failure behavior | PASS | Output replacement, temporary filenames, malformed-length diagnostic text, and failure-side-effect caveats concern externally observable results. The diagnostic is literal interface data, not a copied executable expression. |
| Comparison uncertainty | PASS | The equality caveat warns that duplicate normalized index keys lack a safe predicted ordering. It neither supplies the comparator's internal steps nor directs an implementer to reproduce an out-of-record read. |
| Fixture consistency spot checks | PASS | The coordinate bytes, signed magnitude encodings, six-record stable order, index locators, header extent, region-1 assignment, and F4 record/byte counts are consistent with the inspected definitions. These checks remain source-derived reasoning. |
| Evidence labeling | PASS | The specification expressly labels F1–F5 and the header as predictions, reports no runtime-recorded vectors, and requires separately retained actual captures before acceptance. |

Static review total: **8 checks, 8 PASS, 0 FAIL**. The fixture spot checks are
not an exhaustive validation of all settings or all predicted header bytes.

The order of catalog conversion and indexing describes caller-visible data
relationships: index locations refer to the finished catalog. It does not
transfer the original sorting component's implementation structure. Likewise,
the recording section describes future test orchestration, not replacement
implementation instructions. Permitted API identifiers and numerical layouts
were not treated as evidence of copying.

## Required revisions

**None for this review's content boundary.** The existing qualifications in
“Evidence and clean-room boundary,” “Equality caveat,” “Recording by the
orchestrator, outside the shipped product,” and “Remaining characterization
and review” must continue to accompany the expected vectors. In particular,
the static PASS must not be used to relabel predictions as captured behavior.

## Expected vectors versus runtime evidence

| Evidence class | Available material | Review disposition |
| --- | --- | --- |
| Source-derived expectations | F1–F5 inputs, output inventories, catalog/index bytes, header layout, and predicted ordering in the specification | Permitted specification material; reviewed statically, not promoted to runtime evidence. |
| Actual runtime-recorded evidence | None supplied by the specification; none generated in this review | **NOT RUN / UNCONFIRMED** on both macOS and Linux. No recorded files, executable digests, runtime logs, repeated-run results, or measured output hashes support this review. |
| Future acceptance evidence | The specification requests isolated runs, actual captures, explicit fixture results, and platform/toolchain metadata | Pending. Missing or skipped recordings cannot count as passing tests. |

Header initialization, platform line endings, duplicate normalized keys, empty
index behavior, and the other listed characterization cases remain unconfirmed
by execution. No replacement, deployment, signing, notarization, verification,
publishing, commit, push, or third-party contact was performed. This document
adds the independent content review only; it does not close those other gates.
