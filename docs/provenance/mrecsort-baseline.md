<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Original fixed-record sort baseline (T5.1)

A fresh `codex exec` process with source access authored `docs/specs/mrecsort.md`.
A second fresh process reviewed it for copied expression: 8/8 checks passed,
with no original implementation expression or sorting structure in the spec.
Neither process executed the component. The orchestrator did not read the
restricted sorting implementation and wrote only the synthetic recording harness.

The unshipped recorder executes the actual catgen CLI inside the repository's
Apple Silicon build VM or isolated Linux AArch64 compiler container. It preserves
inputs, projects, logs and complete outputs, fails on missing files, compares
independent expected bytes, and prints every actual file's hash. The timeout is
bounded; exit status zero alone is insufficient. No application or component
code was executed on the operator host, and no replacement has been implemented.

The actual c27 macOS and Linux recordings match for F1–F5, twice each. The frozen
JSON file manifest is `tests/sort/recorded-vectors.json`. No source-derived output
prediction changed. See the spec's final runtime section for exact source/build
identities and the still-required successful artifact-upload rerun. The original
component and catgen caller remain byte-for-byte unchanged from source main
961c7ad53db4bddba6f0a6afd930b3525cfe5057. Original process logs containing restricted
source are not committed or supplied to the implementer.

The later clean-room implementation must use a third fresh process in a worktree
where the restricted component directory has already been deleted. Its attestation
belongs in `docs/provenance/mrecsort.md`; this baseline record is not that attestation.
