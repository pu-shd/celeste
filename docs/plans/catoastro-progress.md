# catoastro execution progress

Updated 2026-11-08. Target: ready for manual testing. Packaging integration
branch: `catoastro` (from `plan/catoastro`). Source repository:
`pu-shd/catoastro`. Signing, notarization, verification, manual tests and
publication remain out of scope.

## Current work

T0.1 records the owner decisions. T0.2 is preparing the full upstream history
and two existing patches, followed by the provisional VM build and native
automated test. No build blocker is recorded. The guest-only identity check
is required and authorized; the host Keychain stays out of scope.

## Task status

| Issue | Task | Status | Evidence / next action |
| --- | --- | --- | --- |
| [#2](https://github.com/pu-shd/cartes/issues/2) | T0.1 | Decisions recorded; PR pending | [Owner decisions](catoastro-decisions.md); private empty fork confirmed; baseline: 201 tests, zero skips, all local checks pass. Name clearance deferred by owner. |
| [#3](https://github.com/pu-shd/cartes/issues/3) | T0.2 | In progress | Full history cloned locally; checking lock hashes and applying patches before VM build. |
| [#4](https://github.com/pu-shd/cartes/issues/4) | T0.3 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#5](https://github.com/pu-shd/cartes/issues/5) | T0.4 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#6](https://github.com/pu-shd/cartes/issues/6) | T0.5 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#7](https://github.com/pu-shd/cartes/issues/7) | T0.6 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#8](https://github.com/pu-shd/cartes/issues/8) | T0.7 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#9](https://github.com/pu-shd/cartes/issues/9) | T1.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#10](https://github.com/pu-shd/cartes/issues/10) | T1.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#11](https://github.com/pu-shd/cartes/issues/11) | T2.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#12](https://github.com/pu-shd/cartes/issues/12) | T2.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#13](https://github.com/pu-shd/cartes/issues/13) | T3.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#14](https://github.com/pu-shd/cartes/issues/14) | T3.2 | Skipped by owner | O4/O5 explicitly exclude this optional task. |
| [#15](https://github.com/pu-shd/cartes/issues/15) | T4.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#16](https://github.com/pu-shd/cartes/issues/16) | T4.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#17](https://github.com/pu-shd/cartes/issues/17) | T4.3 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#18](https://github.com/pu-shd/cartes/issues/18) | T5.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#19](https://github.com/pu-shd/cartes/issues/19) | T5.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#20](https://github.com/pu-shd/cartes/issues/20) | T6.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#21](https://github.com/pu-shd/cartes/issues/21) | T6.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#22](https://github.com/pu-shd/cartes/issues/22) | T7.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#23](https://github.com/pu-shd/cartes/issues/23) | T7.2 | Skipped by owner | O4/O5 explicitly exclude this optional task. |
| [#24](https://github.com/pu-shd/cartes/issues/24) | T8.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#25](https://github.com/pu-shd/cartes/issues/25) | T8.2 | Skipped by owner | O4/O5 explicitly exclude this optional task. |
| [#26](https://github.com/pu-shd/cartes/issues/26) | T8.3 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#27](https://github.com/pu-shd/cartes/issues/27) | T8.4 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#28](https://github.com/pu-shd/cartes/issues/28) | T9.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#29](https://github.com/pu-shd/cartes/issues/29) | T9.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#30](https://github.com/pu-shd/cartes/issues/30) | T10.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#31](https://github.com/pu-shd/cartes/issues/31) | T10.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#32](https://github.com/pu-shd/cartes/issues/32) | T10.3 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#33](https://github.com/pu-shd/cartes/issues/33) | T10.4 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#34](https://github.com/pu-shd/cartes/issues/34) | T10.5 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#35](https://github.com/pu-shd/cartes/issues/35) | T10.6 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#36](https://github.com/pu-shd/cartes/issues/36) | T10.7 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#37](https://github.com/pu-shd/cartes/issues/37) | T11.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#38](https://github.com/pu-shd/cartes/issues/38) | T11.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#39](https://github.com/pu-shd/cartes/issues/39) | T12.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#40](https://github.com/pu-shd/cartes/issues/40) | T12.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#41](https://github.com/pu-shd/cartes/issues/41) | T12.3 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#42](https://github.com/pu-shd/cartes/issues/42) | T12.4 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#43](https://github.com/pu-shd/cartes/issues/43) | T12.5 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#44](https://github.com/pu-shd/cartes/issues/44) | T12.6 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#45](https://github.com/pu-shd/cartes/issues/45) | T12.7 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#46](https://github.com/pu-shd/cartes/issues/46) | T13.1 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#47](https://github.com/pu-shd/cartes/issues/47) | T13.2 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#48](https://github.com/pu-shd/cartes/issues/48) | T13.3 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#49](https://github.com/pu-shd/cartes/issues/49) | T13.4 | Pending | Follow dependencies and acceptance criteria in the linked issue. |
| [#50](https://github.com/pu-shd/cartes/issues/50) | T14.1 | Partial execution authorized | Only preparation/build/automated candidate work; all owner release stages excluded. |

## T0.2 manifest rule

The owner clarified the comparison on 2026-11-08: compare the complete path
list, file kinds and modes, and every non-Mach-O file hash exactly. For every
Mach-O file require the same path set, arm64 architecture and linked libraries
(`otool -L`). Different Mach-O hashes are expected because SkyChart embeds the
compilation timestamp (including skychart, varobs and catgen). Record all
differences and the comparison result; do not weaken any existing gate.

## Local evidence

- Baseline checks: `work/catoastro-execution/baseline-tests.log` (201 passed,
  no failures, errors or skips; shellcheck, ruff, format, mypy, schemas pass).
- All milestone issue acceptance criteria:
  `work/catoastro-execution/issues.json` (local, ignored).
- History import: `work/catoastro-execution/import.log` (local, ignored).

## Owner items still outstanding

Name clearance, review of draft icons/About/release notes, manual tests,
signing, notarization, verification and publishing. No third-party message
will be sent.
