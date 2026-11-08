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
