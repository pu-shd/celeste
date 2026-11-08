<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Fixed-record sorter replacement provenance

Date: 2026-11-08. Workstream: W5 / T5.2, independent implementation session.
License of newly authored units and tests: GPL-3.0-or-later.

Approved inputs read:

- Owner issue text, process restrictions, and supplied AGENTS instructions.
- Applicable policy `/Users/bino/Downloads/cartes/AGENTS.md`; targeted AGENTS
  existence checks in the worktree and relevant parent directories.
- `docs/specs/mrecsort.md`, including typed API clarification and runtime section.
- `tests/sort/recorded-vectors.json` (approved runtime data).
- Public Free Pascal API documentation:
  [TFileStream](https://www.freepascal.org/docs-html/rtl/classes/tfilestream.html)
  and [CompareText](https://www.freepascal.org/docs-html/rtl/sysutils/comparetext.html).
- This session's newly written files.

The approved specification states that the linked plan/license documents were
absent in the supplied spec worktree. Those linked documents and upstream source
were not fetched here. Applicable policy checks produced no additional worktree
AGENTS contents. An initial filename-only policy search excluded skychart; it did
not read application implementation contents.

New implementation units are `skychart/component/recordsort/cdcRecordSort.pas`
and `cdcRecordCompare.pas`. They replace the required sorting/comparison surface
with independently written stable chunk merges and two-way external disk merges,
native signed small-integer comparison using unaligned-safe copies, and bounded
case-insensitive text comparison. Temporary paths are uniquely allocated in the
destination directory. The original unit names are not supplied as shims.
The orchestrator owns caller/build integration and link-map acceptance.

Initial behavior tests were authored before implementation; direct helper tests
and packaging followed. Files under `tests/sort/cleanroom/`
provide the Pascal driver, direct helper tests, Python standard-library tests,
isolated suite runner, Dockerfile, docker-compose configuration and handoff notes.
Recorded runtime vectors were not modified. Full application fixture recording,
fork CI, packaging CI, VM build and `test.sh --native --automated-only` remain
orchestrator gates. No test, compiler, container, VM or CI execution is claimed.
The Docker image build, compiler diagnostics and runtime tests still require
isolated execution. No gate is weakened by this handoff.

The text helper confines reads to the requested width. The spec's uncharacterized
out-of-record equality behavior is not reproduced; duplicate-key equivalence
outside the approved fixtures remains unclaimed. Additional defensive policies
outside characterized behavior are described in the test README.

Clean-room attestation (textual signature):

I attest that this implementation and its tests were independently written in
this fresh implementation session from the approved inputs listed above. I did
not read restricted implementation source, deleted-file diffs, Git history or
object contents, any other checkout, or existing application implementation files.
No implementation expression was copied. No fetched application/component code
was executed on the operator host. I did not commit, push, initiate workflows,
send third-party messages, read secrets, or perform cryptographic signing,
notarization, verification or publishing.

Signed textually: Codex, independent T5.2 implementer, 2026-11-08.

## Orchestrator integration notes

The implementation-process command audit contains only applicable policy-file
and approved specification/vector reads; no restricted source, source history,
or other application checkout was read. The Pascal implementation logic remains
unchanged during integration; only project copyright metadata was added.
The unexecuted auxiliary Debian/FPC-3.2.2 Docker example was replaced by integration
with the existing pinned FPC-3.2.3 project compiler container. The new Python oracle
helper initially treated omitted large-file hex as empty bytes; a failing helper
check reproduced this before correction. Full size/SHA-256 comparison is retained.

## Fresh-process F4 investigation — 2026-11-08

This follow-up is a separate clean-room investigation. Permitted inputs read
were the owner-supplied instructions and VM result summary, applicable AGENTS
policy, the approved specification and its two review files, frozen
`tests/sort/recorded-vectors.json`, the independently authored units/package
under `skychart/component/recordsort`, the independent cleanroom tests, and
`tests/sort/record_vectors.pas`. This provenance file was read to append the
required attestation. Filename-only discovery also listed the baseline
provenance path; its contents were not read. No original component, application
source, history, other checkout or upstream implementation was read.

The owner reports that the first macOS VM build compiled, passed nine comparator
checks and the full F1/F2/F3/F5 manifests, and failed only F4's catalog SHA-256
and exact bytes in both runs: 2,646 checks, four failures, ten cases. These are
supplied execution results, not executions performed by this investigator.

Static inspection found no reliable defect warranting a sorter change. With
14-byte records, the 262,144-byte budget yields 18,724 records / 262,136 bytes
per chunk. F4 has two initial runs of 18,724 and 11,276 records and one disk
merge. Inspection covered chunk tail handling, record-based stream seeks,
independent left/right streams, exhaustion before comparison, left-first
selection on equal keys, run-length advancement and final copying. The code
appears consistent with stable merging, but this is not a runtime correctness
claim or an explanation of the observed F4 failure. No speculative sorter fix
or claimed failing sorter regression was introduced.

Changes are limited to diagnostic test work and this provenance addition:

- `tests/sort/cleanroom/record_mismatch.inc` computes a diagnostic for the first
  byte mismatch or unequal-length boundary, showing zero-based byte/record
  offsets, lengths and at most one 14-byte record from each side.
- `tests/sort/record_vectors.pas` emits that diagnostic after each existing
  failed catalog comparison, with fixture, repeat and filename context.
  It retains the original exact-byte assertion, recorded hashes, expected
  bytes, check counting, summary, exit policy and all gates.
- `tests/sort/cleanroom/diagnostic_tests.pas` supplies nine explicit checks for
  equal buffers, a first mismatch at the F4 chunk boundary despite a later
  mismatch, missing/partial records and extra bytes. The standalone test and
  container/VM handoff are documented in the cleanroom README. The existing
  runner is unchanged.

Validation status: manual static review only. The diagnostic helper, its nine
checks and the modified recording harness are **UNCOMPILED / UNEXECUTED** by
this investigator. No Pascal/application execution, container/VM run, dependency
installation or CI was performed. The orchestrator must compile/run the new
diagnostic checks in isolation and rerun the unchanged full fixture gate; F4
remains unresolved pending its first-mismatch evidence. Frozen specification,
vectors, required hashes and replacement sorter units were not changed.

Follow-up clean-room attestation (textual signature): I independently authored
the diagnostic additions from the permitted material above. I did not access
restricted implementation, secrets/Keychain, history or other checkout; execute
host Pascal/application code; commit, push or initiate CI; or sign, notarize,
verify or publish artifacts. This signature is textual, not cryptographic.

Signed textually: Codex, independent fresh-process T5.2 F4 investigator,
2026-11-08.

## Scratch reservation correction — 2026-11-08

This independent follow-up used only owner instructions and supplied c30 VM
diagnostics, applicable AGENTS policy, the approved specification/reviews,
previously authored replacement/tests, and this provenance file. Filename-only
discovery listed the baseline provenance path; its contents were not read.
Public primary runtime references additionally consulted were:

- [GetTempFileName API](https://www.freepascal.org/docs-html/rtl/sysutils/gettempfilename.html).
- [Pinned FPC runtime source](https://gitlab.com/freepascal.org/fpc/source/-/raw/12e49a77d1c5b801fe8e4a2f77df27aa3dce848b/rtl/objpas/sysutils/osutil.inc),
  limited to validating the supplied temporary-name contract; no implementation
  expression was copied.
- Public APIs for [CreateGUID](https://www.freepascal.org/docs-html/rtl/sysutils/createguid.html),
  [CreateDir](https://www.freepascal.org/docs-html/rtl/sysutils/createdir.html)
  and [RemoveDir](https://www.freepascal.org/docs-html/rtl/sysutils/removedir.html).
  The linked OnGetTempFile documentation was also requested but unavailable.

The owner reports both c30 F4 failures at byte offset 8, record index 0, with
equal 420,000-byte lengths: actual `00512502002a751542303031dc05` (B001),
expected `00512502002a75154130303118fc` (A001). F1/F2/F3/F5 and all nine
comparator and nine diagnostic checks passed. These are supplied VM results,
not executions performed in this follow-up.

The previous investigation's lack of a reliable defect is superseded by the
public runtime contract: the pinned default temporary-name routine selects a
currently unused name without creating/reserving a file. The replacement
requested both names before creating either file. Consequently both could
identify one path, and opening the merge destination could truncate its source.
This is a confirmed unsafe allocation sequence consistent with an F4-only
external-merge failure, not a claim that the supplied VM failure has been
reproduced or resolved at runtime.

Before modifying the replacement, a new eighth Python regression and its driver
callback were authored to force repeat unused names and check all F4 output
bytes plus the unchanged frozen size/SHA-256. A standalone native Pascal
regression was also authored before the fix: 80,001 records, five chunks, three
merge passes, full stable byte comparison, repeat sorting, input preservation,
and scratch cleanup on success and a deliberately raised disk-merge comparator
exception. These tests are expected to fail with the previous implementation;
no red/green execution is claimed. The native suite requires ten explicit
passing checks. The existing seven Python tests remain, with the enforced
unskipped count increased to eight. The Linux container runner additionally
requires the native regression's completion marker; native macOS compile/run
instructions are in the test README because integration scripts are outside
the permitted edit boundary.

The replacement now reserves a GUID-named directory in the destination parent
using public APIs. Only successful directory creation establishes ownership;
creation failure leaves the candidate untouched. Two different fixed run paths
inside that owned directory prevent source/destination aliasing. Cleanup runs
on every exit, attempts both run-file removals and directory removal even if a
prior removal fails, and reports cleanup failure explicitly. Chunk sorting,
merging, comparators and fixture expectations were not otherwise changed.

Validation status: **all tests UNCOMPILED / UNEXECUTED** in this follow-up;
manual source review only. No host Pascal, application, compiler, container,
VM, dependency installation or CI execution occurred. Frozen vectors,
specifications, acceptance requirements and existing gates were not modified
or weakened. The orchestrator must run the container/native regressions and
unchanged full F1–F5 twice-run gate before asserting runtime resolution.

Follow-up clean-room attestation (textual signature): I independently authored
these replacement/test changes from the permitted material above. I did not
read original application/component implementation, deleted-file diffs,
history, object contents or another checkout. No implementation expression was
copied from the public runtime reference. I did not execute host Pascal code,
commit, push, initiate workflows, contact third parties beyond the explicitly
requested public documentation/runtime reads, access secrets/Keychain, or
perform signing, notarization, verification or publishing. This attestation is
textual, not cryptographic; all earlier textual attestations are preserved.

Signed textually: Codex, independent T5.2 scratch-reservation implementer,
2026-11-08.
