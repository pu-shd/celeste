<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Numeric edit clean-room provenance

T6.1 separate specification-author and independent reviewer processes produced
[the static API](../specs/enhedits.md), its historical reviews, and the measured
[runtime addendum](../specs/enhedits-runtime.md). The original component directory
is still intact at this stage. No replacement has been written.

The H1 manifest records1695 cases,147 Float/Long edit instances and40 direct
MouseUpDown instances, with70 application UI roots. The macOS original oracle
was captured in candidate4.3-5054-c36, source
7fbcc3b520b35629404dbc3257c5d01183e81ecc, pinned FPC3.2.3 and Lazarus
62c14a4d18c81f222127d42ce9b89b922c63fcbf, in the repository macOS27.2arm64VM.
Originalsource hashes are in tests/edits/inputs.json. No application/Pascal code
was executed in the operator account.

VM build log: /Users/bino/cartes-work/sign/4.3-5054-c36/arm64/logs/build.log.
The original run passed1695 cases/36592checks/0failures; a second fresh process
compared all observations and passed38289checks/0failures. The full JSON between
explicit log markers was frozen unchanged. Normal fetch/build/native automated
candidate checks passed; manual tests remain unrun. Candidatec35 also passed the
same repeatability checks but did not yet export the raw JSON before VM cleanup.

Linux recording and final CI acceptance are pending. A180second recorder limit
and explicit per-resource progress make missing/hung results fail visibly.
Historical B1's2075 cases remain unapproved and unexecuted; none is called passed.
T6.2 will require a separate implementation process after complete physical
removal of the encumbered directory, followed by its own signed attestation and
exact frozen-oracle comparisons. This document makes no such attestation yet.

The first bounded Linux run42549286032 loaded all70 resources, then timed out
without a complete original report. It is a failure, not a recording. The harness
now prints case/fixture progress and converts asynchronous GUI callback errors
to explicit failing reports instead of a hidden modal dialog. No oracle bytes
or component implementation are changed by that diagnostic step.

Diagnostic c45 resolved the asynchronous fault through the exported linker map:
pu_planetinfo.Tf_planetinfo.PaintBox1Paint ran during the first parse probe,
without that form's normal application image context. Isolated-resource paint
callbacks are now quiesced alongside the existing lifecycle/timer quiescence.
Numeric event listeners and constructor-installed wheel handlers are untouched.
The independent standalone report checker accepts the frozen original and rejects
a deliberately incomplete1694-count fixture, and now rejects failed/partial GUI
reports regardless of a GUI exit handler's status. Full frozen comparison remains
mandatory before any replacement; c43's logger compile failure and c44/c45's
explicit callback failures are retained as failed attempts, not original passes.

## Linux original capture and normal frozen gates

Full fork CI42556121738 passes from source
b6f721f7b78a48ba0e51b8ba3cd50127819d302a. Its isolated Linux ARM64
artifact records1695 cases/36598 checks/zero failures with original_recording=true;
a second fresh process compares every observation and passes38295 checks/zero
failures. The downloaded original and repeat case arrays are exactly equal.
Original Linux JSON SHA256:
`d8f43e28debe30ca6eba44fcbe11dba04b4a369e660dbc72f0835bd8f5b10de2`.
Original macOS JSON SHA256 remains unchanged:
`a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c`.
All1695 Linux and macOS case objects are identical. Input and UI manifest hashes
remain unchanged. Only platform metadata and six additional harness assertions
differ from the earlier macOS recording. Existing historical failures above are
retained. This is runtime evidence, not a clean-room implementation attestation.

Both normal platform build hooks now use --compare against their required frozen
original oracle. A first-red regression protects both exact oracle hashes, case
identity/completeness and explicit comparison hooks. Recording remains a diagnostic
mode available only for unchanged original sources; it cannot regenerate an oracle
from a replacement. Independent Linux measured-spec review and final CI/VM frozen
comparison evidence are recorded separately before T6.1 acceptance.

The fresh Linux runtime reviewer reports16PASS/0FAIL/0PENDING in
docs/specs/enhedits-linux-runtime-review.md, approving the unified H1 automated
specification. Historical failed reviews remain retained; no frozen vector changed.
