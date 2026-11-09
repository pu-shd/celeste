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

## Independent clean-room implementation attestation — 2026-11-08

I, Codex, the independent implementation session for T6.2, attest that I wrote
`skychart/component/catoedits/{cdcEdits.pas,catoedits.pas,catoedits.lpk,Makefile.in}`
independently after the encumbered component directory had been physically removed
and committed. The working branch is `ws/T6.2-catoedits`. I did not author or review
the behavioral specification. No other agent/session was invoked.

Behavior was derived only from the four approved specifications/review and the
four frozen input/oracle files below. The exact file identities used are:

| File | SHA-256 |
| --- | --- |
| `docs/specs/enhedits.md` | `f6b42f23497c57eec95ec3f6f8de01b69311b566f2af75aa7d10a2c88ba7d035` |
| `docs/specs/enhedits-runtime.md` | `3a4528364421f5b5a53f2feea83c4b7f0fbd8db011722077e3cf6e1ff4270eae` |
| `docs/specs/enhedits-linux-runtime.md` | `08d7c0fef2cd7c465c81248514821877efdf70936078a31904cc9119b3c435e9` |
| `docs/specs/enhedits-linux-runtime-review.md` | `6c58a312ac177ffac38ccb0116c7931bc35db381e9651ec879c7d5a6aa50064a` |
| `tests/edits/inputs.json` | `4c5ecf5740af792edc088ac3bcb9e77f230b05a291f12903465fc7ee16675dd8` |
| `tests/edits/ui-manifest.json` | `694711fb441460615783aea56dd1738a365725e8b72c49c9e00eb1d9351db1db` |
| `tests/edits/original-aarch64-darwin.json` | `a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c` |
| `tests/edits/original-aarch64-linux.json` | `d8f43e28debe30ca6eba44fcbe11dba04b4a369e660dbc72f0835bd8f5b10de2` |

Public API references supplied by the task and approved specifications:

- https://lazarus-ccr.sourceforge.io/docs/lcl/stdctrls/tcustomedit.html
- https://lazarus-ccr.sourceforge.io/docs/lcl/comctrls/tcustomupdown.html
- https://www.freepascal.org/docs-html/rtl/sysutils/index-5.html

These URLs were used as reference identities in the contract, not fetched during
this implementation session: the task prohibits third-party contact. No fetched
source or undocumented original implementation was consulted. The replacement
uses public LCL TCustomEdit and RTL parsing/formatting APIs. TMouseUpDown stays in
the separately licensed, retained radec dependency, as explicitly permitted by
the approved specification; no new version of that class was needed.

I read ordinary application callers, build/package configuration, existing test
harnesses, compliance code and license inventories in this worktree solely to
integrate and verify the replacement. I excluded the deleted enhedits implementation,
all Git object/history content, historical patches/log snippets, archives, upstream
or network implementation sources, every other checkout, credentials, environment
files and keys. The plan is absent at `docs/plans/catoastro.md` in this checkout;
I followed the operating rules and clean-room boundary supplied in the task without
fetching the linked plan. Historical provenance and reviews above remain intact.
No enhedit/enhedits unit, alias, bitmap or resource implementation was recreated.
No frozen evidence, LFM resource, report comparator, license policy or existing
acceptance test was edited.

The replacement preserves separate retained-number and raw-text state, range-read
versus numeric-write behavior, convenience-view limits, locale-sensitive float
formatting, key filtering and exit validation. All consumers/build paths now use
cdcEdits/catoedits. New linker-map gates require replacement-unit evidence and
reject either retired unit in application and vector maps. Missing maps fail.
The existing pinned Dockerfiles/Compose services and both platform comparison
hooks deliver the unchanged 1695-case harness, including all 70 UI roots, through
the replacement branch. CI uploads the link maps with its existing evidence.
Only seven REUSE and two ScanCode exceptions for actually deleted files were
removed; every retained exception/hash and historical license decision is intact.

Verification performed through the project's `.venv` and
`cartes.runner.SubprocessRunner`, with external commands passed as argument lists:

- Before implementation: all three new integration/map regression tests failed
  for missing replacement, missing map validator and missing build hooks.
- After implementation: 13 edit integration/frozen-manifest tests passed, no skips.
- Full local Python compliance suite: 182 passed, 1 failed, 0 skipped; JUnit output
  is `build/test-results/t62.xml`. The failure is
  `test_interpretation_inventory_covers_both_system_units_and_exact_source_hashes`:
  the necessary uses-clause changes in `fu_config_system.pas` and
  `pu_config_system.pas` invalidate their pinned license-provenance identities.
  Those units also have unresolved ScanCode exception records. Neither those
  records nor `docs/provenance/indi-or-later.json` was rehashed to hide this failure.
- Ruff lint and format checks passed over all configured paths. Mypy passed all
  37 configured source files. Shellcheck passed the two edited scripts.
- REUSE lint emitted known pre-existing findings; the unchanged policy accepted
  3517 files with 2178 explicit known exceptions, zero policy errors and
  `release_approved: false`. Reports: `build/t62-reuse{,-summary}.json`.
  The runner's stdout_path merges stderr; a first report included the REUSE
  deprecation warning and was rejected as invalid JSON. A fresh run saved only
  Result.stdout and the policy then passed. No parser/gate was weakened.
- Offline Docker test-image build was attempted with `--network=none --pull=false`;
  the sandbox denied Docker Buildx's write to its operator-account activity path
  before any build stage ran. No permission escalation followed. A second attempt
  using the offline legacy builder (`DOCKER_BUILDKIT=0`) reached the dependency
  step, then failed with exit 100 because git could not be installed with networking
  disabled. No third-party contact was enabled. The failed intermediate container
  was removed. No local ARM64 compiler image is available.

Compiled execution did not occur in the operator account or elsewhere in this
session. The frozen 1695-case replacement comparisons, actual form instantiation,
application link maps, Linux compiler/packaging CI, macOS VM build and
`test.sh --native --automated-only` remain **UNRUN**, not passed. The only checked-in
test.sh here is `scripts/test.sh`, which supports --local/--container, not the
external native build-driver command. No other checkout or VM was inspected.
Full ScanCode execution is also unrun; the retained exception/hash mismatch is an
explicit blocker, not an exception update. No CI was initiated, no sign/notarize/
verify/publish stage ran, and no commit or push was made. This is an implementation
attestation, not independent review or acceptance certification.

Signed: /s/ Codex — independent T6.2 implementation session, 2026-11-08.
