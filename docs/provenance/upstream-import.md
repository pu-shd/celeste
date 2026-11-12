# Upstream import and build parity (T0.2)

The private fork is based on `pchev/skychart` tag `4.3-5054`, commit
`b2e4038f70bdff0cf994846aea39dff2c05a03bc`. The clone is not shallow; there are
5,076 ancestor commits. `upstream/4.3-5054` preserves the base. The empty fork's
`main` was initialized at this exact upstream commit; all changes use PRs.

The first two change commits are the packaging patches, in lock order:

1. `4d606118a046a77e0f671e146ef35e0a97d753b6`: qualify BGRABitmap gradient directions.
2. `2774e567a99c79b5e40b596988a5cc75d55447dd`: load bundled libraries from Appdir.

The original patch hashes, vendored binary hashes and license-file inventory
were checked against `upstream.lock.json` before applying any change. The
source worktree is clean. No fetched code was executed on the operator account.
Fork PR: https://github.com/pu-shd/catoastro/pull/1.

## Comparison contract

On 2026-11-08 the owner specified exact matching of the full relative path
list, kinds, modes, symlink targets and every non-Mach-O file hash. Every
Mach-O file must exist in both builds, be arm64 only, and have identical
`otool -L` dependency output, including versions and weak-link markers.
Mach-O hashes may differ because programs embed compilation timestamps.
The report lists every such difference explicitly. This separate comparison
does not change the byte-exact candidate, signing or publication gates.

The implementation is `python -m cartes.parity --baseline PATH --candidate PATH
--output REPORT.json`. Tests were added before implementation. They cover
missing/extra paths, file contents, modes, kinds, symlink targets, Mach-O
classification, architecture, library versions, weak-link markers, and empty
or unparsed output. The tests run in the existing Docker and local suites.

## Baseline evidence

`4.3-5054-c2` (original packaging inputs) passes the VM build and native automated
checks. Compared with the preceding `4.3-5054-c1` candidate:

```text
result: pass
baseline_entries: 1306
candidate_entries: 1306
non_macho_files: 1245
macho_files: 13
expected_macho_hash_differences: [libgetdss.dylib]
differences: []
```

Full local output: `work/catoastro-execution/baseline-c1-c2-parity.json`.
VM log: `/Users/bino/cartes-work/sign/4.3-5054-c2/arm64/logs/build.log`.
Native report: `/Users/bino/cartes-work/sign/4.3-5054-c2/arm64/reports/native-candidate.json`.
## Fork main evidence

Fork PR #1 merged as `4cbe8f559a9e2c12e82b40fa0892ee029be05c7c`.
Packaging PR #54 pins that exact commit with no remaining patches. The
fork build-input tar SHA-256 matches the baseline exactly:
`545acd49782e6c8deb67750b6aa15c5937d1db89950cae407e32b6bb48eaf2ee`.

Provisional `4.3-5054-c4`, fetched from fork `main`, built successfully in
throwaway VM `cartes-build-4.3-5054-c4-f9fd17dd`; all seven boundary checks
passed. Comparison with the c2 packaging baseline:

```text
result: pass
baseline_entries: 1306
candidate_entries: 1306
non_macho_files: 1245
macho_files: 13
expected_macho_hash_differences:
  libgetdss.dylib
  skychart.app/Contents/MacOS/skychart
  varobs.app/Contents/MacOS/varobs
differences: []
```

Full local output: `work/catoastro-execution/fork-main-c2-c4-parity.json`.
Build log: `/Users/bino/cartes-work/sign/4.3-5054-c4/arm64/logs/build.log`.
Automated native report:
`/Users/bino/cartes-work/sign/4.3-5054-c4/arm64/reports/native-candidate.json`.
The automated test exited 0; launch and no-crash checks both passed. Manual
checks remain out of scope and the tested stage remains incomplete.

Packaging CI on the fork-main pin passed:
https://github.com/pu-shd/navceleste/blob/packaging/docs/evidence/cartes/runs.md#run-42495921655.
The private source verification uses a repository-scoped, read-only deploy key;
its private value is stored in CI secrets and never enters a build VM.

