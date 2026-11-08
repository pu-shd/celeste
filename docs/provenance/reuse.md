<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# REUSE adoption and unresolved provenance (T0.5)

The baseline scan with pinned REUSE 6.3.0 covers 3,456 files; only 162 have
machine-readable licensing. SPDX additions and DEP5 metadata preserve the
project-wide GPL-2.0-or-later grant for headerless project files, explicit
GPL-3.0-or-later grants, and the component grants recorded in the catoastro
plan. Original notices and copyright statements remain in place. CALCEPH's
existing CeCILL-2.1 option is elected. Existing modified LGPL linking
permissions and the Modified Artistic text are preserved as custom license
texts; these identifiers do not claim a new grant.

No new license is assigned to unresolved code or data. Exact paths, SHA-256
hashes, reasons and task issue links are recorded in `.reuse/known-exceptions.json`.
This includes known encumbered components, unresolved data provenance, vendor
archives and small third-party-derived helpers awaiting their workstreams.
The inventory is large because it includes legacy inputs and unshipped tooling
as well as compiled code. It must never be described as a license-clean source
or release approval.

The raw `reuse lint --json` result retains every unresolved finding and exits
nonzero while they exist. The separate policy permits only the exact recorded,
unchanged baseline files. New or changed unknowns, missing results, unparsed
categories and global REUSE errors fail. CI compares the exception inventory
against the PR base; exceptions may only shrink, never grow or change hash.
Successful baseline handling is reported as `pass-with-known-exceptions` with
`release_approved: false`, distinct from a clean `pass`.

All source metadata remains subject to the planned ScanCode check, per-component
provenance and final link-map/data gates. REUSE metadata alone establishes no
new license rights. T1.1 and T8.1 memos remain separate tasks.

Tests were added before the policy implementation, covering unchanged exceptions,
new/changed files, missing tool results, duplicate rows, unknown categories,
clean metadata and a shrinking inventory. Run `./scripts/test.sh --local` in
this fork or use the pinned Docker test image with `docker-compose`.
The raw scan, explicit exception summary and nonempty test report are CI artifacts.

## Initial validation

The local and Linux arm64 Docker suites both pass 11 tests with zero skips,
plus shellcheck, ruff, formatting and mypy. The current full-tree report covers
3,469 files with 2,297 explicit unresolved exceptions and no global lint errors.
The baseline gate reports `pass-with-known-exceptions`, never release approval.
All 202 modified Pascal files were checked against their original Git blobs:
removing only the added SPDX line reproduces each original file byte-for-byte.
Thus no original Pascal expression or behavior was edited in this task.

The numerous unresolved data/input files remain assigned to T10 and T8.4;
compiled encumbered directories are assigned to their removal/replacement tasks.
Their exact hashes are frozen in the exception inventory, not relabeled under GPL.
