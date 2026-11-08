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

## Independent runtime-addendum review — 2026-11-08

**PASS: clean-room content boundary and frozen-vector consistency. FAIL / OPEN:
full operational acceptance.** This fresh, separate source-access reviewer
reviewed the runtime addendum, `tests/sort/recorded-vectors.json`, and
`docs/provenance/mrecsort-baseline.md` against the original component in this
worktree. The two original sorting/comparison units and package unit were read
solely for comparison. No copied sorting expression, translated procedure,
pseudocode, or implementation structure was found in the added material. The
observations are independently worded descriptions of observable results;
inventories, byte sequences, record counts, hashes, build identities, and
invocation outcomes are interoperability or provenance data. F4's declarative
output pattern specifies payload order without prescribing how to sort it.

This section supplements the earlier review without changing its historical
8/8 static result. The earlier statements that runtime evidence was unavailable
describe that earlier review. The original fixture tables remain source-derived
expectations; the separately labeled JSON is supplied runtime-recorded evidence.
Reconstructing expected bytes for the checks below does not itself create new
runtime evidence or prove how the recordings were obtained.

| Additional documentary check | Result | Finding |
| --- | --- | --- |
| Runtime prose versus original expression/structure | PASS | No transfer of sorting implementation was found. |
| Frozen JSON content boundary | PASS | Declarative file names, lengths, digests and bytes contain interoperability data, not replacement code. |
| Baseline provenance boundary | PASS | Source review, recording, and future replacement authorship remain distinct; this is not replacement provenance attestation. |
| Source-derived versus recorded labeling | PASS | The addendum identifies later observations separately and preserves the unresolved characterization cases. |
| Repetition and platform claims | PASS | The supplied account describes F1–F5 twice on each of two platforms: 20 fixture executions with matching manifests. JSON records two runs per platform but stores one common manifest per fixture; this review does not independently authenticate four raw manifests or execution logs. |
| Operational-evidence wording | FAIL | The addendum's claim that raw evidence is in “successful subsequent CI artifacts” is unsubstantiated by the supplied failed-run record and outstanding green-rerun requirement. It must not be treated as an achieved upload gate. |

Additional documentary total: **6 checks, 5 PASS, 1 FAIL**. The single failure
concerns evidence status, not copied expression or vector disagreement. The
claim of successful subsequent artifacts needs correction or separately
identified successful evidence before operational acceptance. Only this review
document is changed, as requested.

The independent data checks used an ephemeral standard-library Perl checker,
not the application, component, or repository recording harness. Expected
catalog/index bytes and all 1,251 header bytes were constructed from the
specification; hashes were recomputed from those bytes and compared with the
frozen JSON. No expected value was substituted into the recording.

| Fixture | Manifest entries | Checks | PASS | FAIL |
| --- | ---: | ---: | ---: | ---: |
| F1 | 52 | 157 | 157 | 0 |
| F2 | 52 | 157 | 157 | 0 |
| F3 | 52 | 157 | 157 | 0 |
| F4 | 51 | 154 | 154 | 0 |
| F5 | 52 | 157 | 157 | 0 |
| Fixture identity/coverage | — | 1 | 1 | 0 |
| Total | 259 | 783 | 783 | 0 |

The 783 checks comprise one exact F1–F5 coverage check, five complete inventory
checks (including duplicate, missing and extra names), 259 byte-length checks,
259 SHA-256 checks, 258 exact small-file hex checks, and one check that F4's
large data file omits inline hex. Empty-file bytes and hashes are included.
The checker reported explicit counts and exits unsuccessfully on a failure or
empty check run. These are data-consistency checks, not 783 component executions.

All five complete headers agree with the specification and share SHA-256
`4fc016fa2d6263398fc3dda339fc81e9816a7075b162d8f5ebc0694540245a9a`.
F1/F3 contain the specified six catalog records and index locators; F2 contains
the single B001 record and corresponding index entry. F5 contains exactly the
25-byte rejected line with LF and 50 empty data files. F4's specified 10,000
A001 records followed by 10,000 B001/C001 pairs produce 30,000 records and
420,000 bytes, with SHA-256
`41f10acb405e6dcc7e72a1f4532b23743c5587a0ff3f54768f8cdb5eb4120470`,
matching its frozen manifest. This confirms the expected pattern's digest;
no raw F4 runtime file was independently inspected in this review.

Remaining operational gates:

- Linux run `42530378659` remains **FAILED / NOT ACCEPTED**: fixture comparisons
  reportedly passed, but artifact upload failed because directory traversal
  permissions prevented access. A script correction is not a passing rerun.
  Require a fully green rerun, successful evidence upload and retention, and
  confirmation of the repeated fixture comparisons. No workflow was started or
  contacted by this reviewer.
- Retain and assess the raw repeated-run manifests, logs, executable/toolchain
  identities, and macOS VM/native candidate report. The c27 results and 552
  fixture checks plus nonempty-run guard are supplied recorder claims, not
  additional executions or independent gate validation by this reviewer.
- Keep the broader characterization list open, including duplicate normalized
  keys, empty inputs/indexes, append cases and failures. F1–F5 do not resolve it.
- Before replacement work, provide only approved specification/data to a fresh
  implementer with the restricted component removed. Replacement provenance,
  containerized tests, lint/format/type checks and other required acceptance
  gates remain later work; this review supplies no replacement approval.

No application/component execution on the operator host, application edits,
other checkout or source-history reads, commits, pushes, third-party contact,
sensitive-file access, signing, notarization, verification, or publishing was
performed. Only the review document was written; no test suite, container,
dependency installation, or replacement implementation was added.
