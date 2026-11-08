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
