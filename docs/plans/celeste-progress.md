# Celeste execution progress

Updated 2026-11-10 UTC. Target: ready for manual testing. Packaging integration
branch: `celeste`; source: `pu-shd/celeste`. Repository, branch, label and
milestone metadata have been renamed; runtime product work is complete.
The current owner-authorized target product is **Celeste**; O2 is cleared.
W12 and T10.8 are complete after the required [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113) full build gate. The accepted
`1.0.0-rc.5` candidate is ready for manual testing; see [handoff](celeste-handoff.md).
The older sections below preserve the prior run and its c74 handoff.

## Current work

W15 upstream tracking is implemented in [packaging PR #145](https://github.com/pu-shd/celeste-archive/issues/206)
and [fork PR #53](https://github.com/pu-shd/celeste-archive/pull/53). Weekly/manual
detection uses the default token with read-only contents and issue write;
new tags produce reviewed, escaped issues and never PRs or merges. The final
run evidence, footprint report, clean-room maintenance rule and exact next
release steps are in [the W15 handoff](w15-handoff.md) and
[the merge procedure](../upstream-merge.md). The base remains 4.3-5056; no newer
upstream release was merged. Existing release/rights blockers stay unchanged.

A new owner-authorized run follows the c74 handoff. W12 deferral is lifted;
Celeste name clearance is **cleared**. First merge upstream4.3-5056 ([Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113)) and
pass the full VM build/native suite before any rebrand change. The tagged diff
contains two commits changing only Sesame requests and the Celestrak endpoint;
no removed component or clean-room implementation changes. Native original-source
URL vectors record25 checks/13 failures before the merge and25/0 afterward.
Source PR40 passed all four CI jobs and merged;293 local source checks pass with no skips.

Then execute T12.8 (fork rename only; cartes keeps its repository name), T12.1/
.3/.4/.5/.7, icon drafts, and T10.8/#117. Bundle IDs use
`io.github.pu-shd.celeste` and `.varobs`/`.catgen`. After [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113), versions use
`4.3-5056-cN --provisional` until T12.7 establishes product versioning. The final
report for this run will be `docs/plans/celeste-handoff.md`.

Rebrand approach: one branding unit owns all product identity; other units
reference it. Preserve upstream PO files through an overlay/build substitution.
Preserve T12.6 notices and CHANGES.md during rebranding; this latest instruction
supersedes the earlier notice-renaming requirement. Add a checked allowlist and
report of upstream files changed by branding, compared with upstream4.3-5056 and
the accepted prebrand fork. Historical evidence remains unchanged.

T10.8 measures Gaia's naked-eye gaps, fills only those from a documented US public-
domain source if available, otherwise BSC5 factual rows with attribution. Never
ship Hipparcos/Tycho-derived data. Previous hard limits remain in force.

The sections below retain the first run's historical evidence; its handoff is
`celeste-handoff-c74.md`. T13.4 global rights remain unapproved pending this work.

## Task status

| Issue | Task | Status | Evidence / next action |
| --- | --- | --- | --- |
| [#2](https://github.com/pu-shd/celeste-archive/issues/62) | T0.1 | Done | [Owner decisions](celeste-decisions.md); private empty fork confirmed; baseline: 201 tests, zero skips, all local checks pass. Name clearance deferred by owner. |
| [#3](https://github.com/pu-shd/celeste-archive/issues/63) | T0.2 | Done | [Fork PR #1](https://github.com/pu-shd/catoastro/pull/1) merged; main `4cbe8f559a9e2c12e82b40fa0892ee029be05c7c`; c4 VM build/native automated and full c2/c4 parity pass. [Provenance](../provenance/upstream-import.md). |
| [#4](https://github.com/pu-shd/celeste-archive/issues/64) | T0.3 | Done | [PR #54](https://github.com/pu-shd/celeste-archive/issues/123) merged; c4 VM/native/parity and 227 local tests passed; private-source CI green. |
| [#5](https://github.com/pu-shd/celeste-archive/issues/65) | T0.4 | Done | [PR #55](https://github.com/pu-shd/celeste-archive/issues/124) merged; c5 VM/native pass; four arm64 maps parsed with no errors; all expected blockers detected. |
| [#6](https://github.com/pu-shd/celeste-archive/issues/66) | T0.5 | Done | [Fork PR #2](https://github.com/pu-shd/catoastro/pull/2), [packaging PR #57](https://github.com/pu-shd/celeste-archive/issues/125) merged; c6 VM/native and both CI suites pass. Frozen unresolved rights are not release-approved. |
| [#7](https://github.com/pu-shd/celeste-archive/issues/67) | T0.6 | Done | [Fork PR #4](https://github.com/pu-shd/catoastro/pull/4) merged; combined CI run 42506452388 all green; 54 local tests; c9 VM/native/parity pass; [packaging PR #59](https://github.com/pu-shd/celeste-archive/issues/127). 221 unapproved findings remain frozen. |
| [#8](https://github.com/pu-shd/celeste-archive/issues/68) | T0.7 | Done | [Fork PR #3](https://github.com/pu-shd/catoastro/pull/3) merged; all three ELF64/AArch64 programs compiled in CI; c8 VM/native pass; packaging PR #60. |
| [#9](https://github.com/pu-shd/celeste-archive/issues/69) | T1.1 | Done | [IPro memo](../provenance/turbopower-ipro.md) and complete 97-file hash/notice inventory; O3 already directs replacement. T1.2 follows. |
| [#10](https://github.com/pu-shd/celeste-archive/issues/70) | T1.2 | Done | [Fork PR #5](https://github.com/pu-shd/catoastro/pull/5) merged; c13 VM/native, 37 content and 57 real AppKit checks pass; six maps parse with no IPro; full source CI 42511279265 green. [Packaging PR #62](https://github.com/pu-shd/celeste-archive/issues/130); 263 tests; manual questions added. |
| [#11](https://github.com/pu-shd/celeste-archive/issues/71) | T2.1 | Done | [Fork PR #6](https://github.com/pu-shd/catoastro/pull/6); two recorded VOTables (16 columns/14 rows and 4 columns/1 row), five SAMP callbacks; current parser unchanged. 307 compiled assertions pass on macOS c15 and Linux ARM64; full fork CI 42515203898 green. Packaging PR #65. |
| [#12](https://github.com/pu-shd/celeste-archive/issues/72) | T2.2 | Done | [Fork PR #7](https://github.com/pu-shd/catoastro/pull/7), [packaging PR #66](https://github.com/pu-shd/celeste-archive/issues/134); FPC reader port, old directory removed. 58 local compliance tests pass; c18 VM/native, 307 original assertions, 23 XML checks and six HTTP download checks pass. Nine maps parse without XML/IPro. Full CI 42517465942 passes; source PR #7 merged. |
| [#13](https://github.com/pu-shd/celeste-archive/issues/73) | T3.1 | Done | [Fork PR #8](https://github.com/pu-shd/catoastro/pull/8), [packaging PR #68](https://github.com/pu-shd/celeste-archive/issues/136); old library/extraction/UI removed, real DSS plain/gzip FITS harness added. 75 source and 268 packaging local tests pass. c24 VM/native and full CI 42521400285 pass; source PR #8 merged. |
| [#14](https://github.com/pu-shd/celeste-archive/issues/74) | T3.2 | Skipped by owner | O4/O5 explicitly exclude this optional task. |
| [#15](https://github.com/pu-shd/celeste-archive/issues/75) | T4.1 | Done | Source PR #9; packaging PRs #71/#72; c25 VM/native and full CI pass; 520 Horizons states / 8848 assertions, max 6.0773e-11 arcsec. |
| [#16](https://github.com/pu-shd/celeste-archive/issues/76) | T4.2 | Done | Source PR #12 merged; packaging PR #76 pins main. c31 VM/native and full CI 42538240204 pass; 2121 states / 40111 checks, max 0.049583 arcsec. Primary gate unchanged. |
| [#17](https://github.com/pu-shd/celeste-archive/issues/77) | T4.3 | Done | Source PR #16 merged as `9af8401e59fbd2ec89fb2d78849221e23aa1de14`; CI 42546397649 green. c37 VM/build/native pass; no plan404 in app or 13 maps. Packaging PR #79 adds explicit exclusion regressions. |
| [#18](https://github.com/pu-shd/celeste-archive/issues/78) | T5.1 | Done | Source PR #10; packaging PR #73; c28 VM/native and final full CI pass. Five actual catgen fixtures twice/platform; 2646 checks; full byte/hash manifests match. |
| [#19](https://github.com/pu-shd/celeste-archive/issues/79) | T5.2 | Done | Source PR #11 merged; combined CI 42540791462 and main CI 42544997315 green. Exact main c34 fetch/build/native pass; frozen 2646 checks and all sort regressions unchanged. Packaging PR #78. |
| [#20](https://github.com/pu-shd/celeste-archive/issues/80) | T6.1 | Done | Source PR #15; frozen1695-case original oracles on macOS/Linux, independent runtime review16PASS/0FAIL/0PENDING; c48 VM/native and full CI42558117202 pass mandatory frozen comparisons38295 checks/platform. |
| [#21](https://github.com/pu-shd/celeste-archive/issues/81) | T6.2 | Done | Source PR #22/full CI42561495719; independent attestation, old directory gone, all1695 frozen cases/70 UI roots pass on macOS/Linux. c52 VM/native and18-map gate pass;193 source/355 packaging local checks, zero skips. |
| [#22](https://github.com/pu-shd/celeste-archive/issues/82) | T7.1 | Done | Source PR #13 merged as `ea1ecbe4006a287c515b86e4282753cd1d001913` after CI42547859424 passed; c38 VM/native and32 real SQLite checks pass,14 maps contain no MySQL units. Packaging PR #80. |
| [#23](https://github.com/pu-shd/celeste-archive/issues/83) | T7.2 | Skipped by owner | O4/O5 explicitly exclude this optional task. |
| [#24](https://github.com/pu-shd/celeste-archive/issues/84) | T8.1 | Done | Owner O4 accepts the recorded interpretation; source PR #14 merged after CI42547921689 passed. c39 focused VM/native pass. Memo and unsent upstream draft on catoastro; final main also includes separately validated SQLite changes. |
| [#25](https://github.com/pu-shd/celeste-archive/issues/85) | T8.2 | Skipped by owner | O4/O5 explicitly exclude this optional task. |
| [#26](https://github.com/pu-shd/celeste-archive/issues/86) | T8.3 | Done | Source PR #18 merged after CI42549978714 passed. c41 VM/native and110 vector checks pass;15 parsed maps contain only old edit units.168 local checks; primary SLALIB metadata grants recorded, policy unchanged. |
| [#27](https://github.com/pu-shd/celeste-archive/issues/87) | T8.4 | Done | Source PR33 and packaging PR106; c69 VM/native, 31 arm64 maps and 462 polynomial cases pass. Independent CheckLst attestation and frozen behavioral comparisons retained; see acceptance section below. |
| [#28](https://github.com/pu-shd/celeste-archive/issues/88) | T9.1 | Done | Source PR #19, full CI42551970145 and main CI42555948490 pass; c46 VM/native automation passes 13 real About checks. Required literal credit and official product URL are visible; original Pascal Script license retained. |
| [#29](https://github.com/pu-shd/celeste-archive/issues/89) | T9.2 | Done | Source PR #17 merged as d0ce16c12bb0127ca8e011fcd419e62b2f7802cd; CI42549172471 passed; c40 exact checked tree VM/build/native pass; SynEdit GPL alternative notice and pinned-source provenance retained. |
| [#30](https://github.com/pu-shd/celeste-archive/issues/90) | T10.1 | Done | Fork PR #24/main10ce03c4, packaging PR #91; c56 VM/native+24maps pass. All1,226 datasets match installed-tree manifest;1,223 rights remain explicitly pending for W10.2–.7. No pending addition/rehash; strict release mode fails. |
| [#31](https://github.com/pu-shd/celeste-archive/issues/91) | T10.2 | Done | Fork PR27, packaging PR95. c62 VM/native and27maps PASS;1225installed datasets exact, zero extras/missing/changed.239fork/399packaging checks, full CI green. |
| [#32](https://github.com/pu-shd/celeste-archive/issues/92) | T10.3 | Done | Source PR32/packaging PR102; c67 VM/native, all 37 render probes and exact installed data pass. Additional policy-text/ownership follow-up is [Cartes #105](https://github.com/pu-shd/celeste-archive/issues/114). |
| [#33](https://github.com/pu-shd/celeste-archive/issues/93) | T10.4 | Done | Fork PR31; packaging PR101; c65 VM/native/catalogs/maps/data PASS. |
| [#34](https://github.com/pu-shd/celeste-archive/issues/94) | T10.5 | Done | Fork PR28; packaging PR96; c63 VM/native/maps/data PASS. |
| [#35](https://github.com/pu-shd/celeste-archive/issues/95) | T10.6 | Done | Fork PR29; packaging PR98; c64 VM/native/maps/data PASS. |
| [#36](https://github.com/pu-shd/celeste-archive/issues/96) | T10.7 | Done | Source PR30/packaging PR104; c68 VM/native, 37 renders, 1127 installed datasets and complete preferred font/pipeline sources pass. Credits complete; 186 underlying rights rows remain explicit. |
| [#37](https://github.com/pu-shd/celeste-archive/issues/97) | T11.1 | Done | Fork PR #23/mainc8cc0d1e; packaging PR #89. Reprovisioned golden, c55 VM/native/HTTPS+4477 upstream tests and24-map gate pass. Original tarball proven in source archive. Root370 local tests, fork CI42571465270 green. Notices remain T13. |
| [#38](https://github.com/pu-shd/celeste-archive/issues/98) | T11.2 | Done | Fork PR25; packaging PR93. c61 VM/native PASS,27maps/11required PASS,3render probes PASS,5original source archives verified.399packaging/235fork checks. Source-main76f8d24c tree-identical to tested64b6ab12. |
| [#39](https://github.com/pu-shd/celeste-archive/issues/99) | T12.1 | Done | Canonical cu_branding.pas and bounded17-file upstream footprint; accepted rc.1 and rc.3 VM/native builds. Final rc.5 evidence below. |
| [#40](https://github.com/pu-shd/celeste-archive/issues/100) | T12.2 | Done; owner approved | Source PR54/55 and packaging PR147; approved icons installed in accepted rc.6. Full VM build, all seven automated native checks, 47 ARM64 maps, 1325 SPDX files and all icon/source/provenance checks pass. [Accepted handoff](t12.2-icons-handoff.md). |
| [#41](https://github.com/pu-shd/celeste-archive/issues/101) | T12.3 | Done; owner visual review pending | 43 separate PO overlays; original PO bytes and credits unchanged. About/splash actual-widget tests pass; final fixture lifecycle correction is Source PR52. |
| [#42](https://github.com/pu-shd/celeste-archive/issues/102) | T12.4 | Done | Explicit profile-import consent and Celeste private directory; mandatory clean-VM real upstream database/import check passes in rc.3. |
| [#43](https://github.com/pu-shd/celeste-archive/issues/103) | T12.5 | Done | All active HTTP identity consumers read the canonical unit, including the scientific downloader corrected by Source PR51; original scientific producer/oracle bytes retained. |
| [#44](https://github.com/pu-shd/celeste-archive/issues/104) | T12.6 | Done | Source PR36 and packaging PR109; c70 VM/native, pinned 3460-file modification inventory, dated notices and CHANGES.md pass. Later startup changes retain dated metadata. |
| [#45](https://github.com/pu-shd/celeste-archive/issues/105) | T12.7 | Done; owner approved | Owner approved the release notes and DMG README; [issue closed with approval evidence](https://github.com/pu-shd/celeste-archive/issues/105#issuecomment-6824158686). Historical approved rc.5 drafts remain unchanged. |
| [#46](https://github.com/pu-shd/celeste-archive/issues/106) | T13.1 | Done | Root107/113; c74 exact legal/credit and mounted unsigned-DMG proof:61 license files, full NOTICES/CHANGES and34 exact texture credits. |
| [#47](https://github.com/pu-shd/celeste-archive/issues/107) | T13.2 | Implementation done; owner publication pending | Packaging PR108 merged; SPDX2.3 official schema/semantic CI validation and c71 full-file hash proof pass. Attaching the SBOM to a release is excluded by the owner, so [Cartes #47](https://github.com/pu-shd/celeste-archive/issues/107) remains open. |
| [#48](https://github.com/pu-shd/celeste-archive/issues/108) | T13.3 | Done | Root110; c74 actual source archive passes9 full components/8 required groups/54 required files, including the exact startup unit. See handoff for SHA256. |
| [#49](https://github.com/pu-shd/celeste-archive/issues/109) | T13.4 | Blocked | Former default-star finding resolved by [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117);133 other pending data records and source/library rights reviews remain unapproved.501 REUSE/62 ScanCode bounded exceptions remain explicit. |
| [#50](https://github.com/pu-shd/celeste-archive/issues/110) | T14.1 | Partial execution authorized | Only preparation/build/automated candidate work; all owner release stages excluded. |
| [#105](https://github.com/pu-shd/celeste-archive/issues/114) | T10.3 follow-up | Done | Source34 verbatim policy/product evidence and Root107 credit regressions; c74 installed/mounted legal gate passes all34 required credits. |
| [#112](https://github.com/pu-shd/celeste-archive/issues/115) | T12.8 | Done | Private fork/branch/milestone/identifiers renamed; redirects and canonical consumers validated. Normal rc.5 VM/native/artifact proof passes; final evidence below. |
| [#114](https://github.com/pu-shd/celeste-archive/issues/116) | Existing-profile startup | Instrumented; owner manual retest pending | Source39/Root115/116; c74 required clean-VM upstream-profile and trace-revision probe passes. Original owner exit has not been reproduced or proven fixed. |
| [#117](https://github.com/pu-shd/celeste-archive/issues/117) | T10.8 | Done | Closed on normal rc.3 full VM/native/artifact evidence:62793 default stars and actual consented original-source optional flow; no retired/NC observational payload in shipped default/source/DMG. |

| [#92](https://github.com/pu-shd/celeste-archive/issues/113) | Upstream4.3-5056 | Done | Fork PR40/packaging PR121/123; complete 4.3-5056-c2 VM/native and artifact proof pass before rebrand. 31 arm64 maps/11required outputs,37 renders,1127 data,61 legal files/34 credits. |
| [#120](https://github.com/pu-shd/celeste-archive/issues/118) | W15 | Done | Closed with detector, permissions, offline fixtures, CI/manual-dispatch, footprint and end-to-end VM/native evidence. [W15 handoff](w15-handoff.md). |
| [#122](https://github.com/pu-shd/celeste-archive/issues/119) | HTTPS resilience | Done | Source42/Root127;476 local checks, full c4 VM/native/artifact proof;3 live endpoint reports and5 actual native failure cases; four automated candidate checks pass. |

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

Review of draft icons/About/release notes, manual tests,
signing, notarization, verification and publishing. No third-party message
will be sent.

## Baseline build 4.3-5054-c2

- Build log: `/Users/bino/cartes-work/sign/4.3-5054-c2/arm64/logs/build.log`.
- Automated report: `/Users/bino/cartes-work/sign/4.3-5054-c2/arm64/reports/native-candidate.json`.
- Both automated checks pass; manual checks remain unrun and the tested stage is incomplete.
- 1,306 manifest entries, 1,258 files, 13 Mach-O files. c1/c2 comparison: pass,
  1,245 non-Mach-O files identical; only `libgetdss.dylib` differs in Mach-O hash.
- All seven guest boundary checks pass. Golden image `cartes-golden-5977306eb2fd733b`.

## Fork main build 4.3-5054-c4

- Fork main: `4cbe8f559a9e2c12e82b40fa0892ee029be05c7c`.
- Packaging pin: PR #54, candidate commit `7e8ab4173e3f9b1d5e93faa900abb22d5680fb2f`.
- VM build log: `/Users/bino/cartes-work/sign/4.3-5054-c4/arm64/logs/build.log`.
- Automated native report: `/Users/bino/cartes-work/sign/4.3-5054-c4/arm64/reports/native-candidate.json`.
- Automated command exited 0: launch stays alive for 20 seconds, no crash reports.
- c2/c4 parity passes: 1,306 exact path/kind/mode/target entries, 1,245 exact
  non-Mach-O files; 13 arm64 Mach-O files with identical full dependency output.
  Expected binary hash differences: libgetdss, skychart, varobs.
- Full comparison: `work/catoastro-execution/fork-main-c2-c4-parity.json` (local).
- Packaging CI: https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42495921655.
- All 227 local tests pass, zero skips; lint, format, types and schemas pass.
- Native manual questions were not run; no signing, notarization, verification,
  publication or third-party contact occurred.

## Link-map baseline 4.3-5054-c5

Build and automated native test pass. Four exported arm64 maps parse with zero
errors. The standalone gate exits 1 on all expected encumbered components,
including confirmed linked MySQL units. See [link-map evidence](../provenance/linkmap-gate.md).
T0.5 must distinguish documented immutable exceptions from clean licensing;
a metadata lint result with known exceptions is never release approval.

## REUSE foundation c6

Source PR #2 merged to `f8c680768c1515ca1208d99b75dfcd31c1568c84`; its tree is byte-identical to the c6 tested
candidate `bb76f522da6373aa1bd2ffa058d7c35cf1a1a227`. c6 build and automated native
checks passed; all four arm64 maps parse and retain the c5 object/symbol counts.
Fork CI: https://github.com/pu-shd/catoastro/actions/runs/42498665924. Packaging CI:
https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42498823849. Known exceptions remain
unapproved and frozen; no license-clean release is claimed. T0.6 scanner work is
underway in `work/catoastro-execution/source-T0.6`.

## Foundation continuation

T0.5 is merged. T0.6 scanned the complete skychart/varobs input tree (1,130 files,
33.17 MB) with ScanCode 32.5.0 natively on Linux ARM64; zero tool errors, 266.76s.
The initial classifier has 221 review findings, including explicit-license false
positives (HEALPix headers contain the or-later sentence; CALCEPH headers explicitly
offer CeCILL v2.1). These remain conservative pinned findings, never a license-clean
claim. The policy binds every result to the exact source hash and full input list.
Raw local report: `work/catoastro-execution/source-T0.6/build/scancode-baseline.json`.

T0.7's first CI run failed due to concurrent top-level Lazarus targets building
fpdebug before LazUtils Maps. The fix serializes dependent targets and preserves
Docker image-build logs. The GTK2 build then reached application compilation and exposed missing output directories after cleaning; those are now created explicitly. The latest CI run is being monitored; no gate was removed.

Local Docker capacity is constrained by unrelated running containers. Cleanup was
limited to this task's scanner image/cache records. Scanner cache/temp output now
uses the project's ignored build directory; unrelated containers, data and VMs were
left untouched. No host signing credentials or owner release stages were used.

## Linux compile foundation c8

Fork PR #3 merged to `bbccbfa5f9bf5f882c1b95451e001133030560cd`; its tree is identical to tested source
`5ef8b7c7732edbf78f8201e562916fa722f649d1`. Fork CI run 42505474973 passed,
with cdc, varobs and catgen ELF64/AArch64 evidence. c8 VM build and native
automated checks passed. All four maps parse without errors; known remediation
findings remain unchanged. VM log: `/Users/bino/cartes-work/sign/4.3-5054-c8/arm64/logs/build.log`;
report: `/Users/bino/cartes-work/sign/4.3-5054-c8/arm64/reports/native-candidate.json`.

## Combined foundation c9

Candidate `9d2216f84e999bd9490b97fcf97eae1108d74879` includes both the scan and
Linux compile foundations. c9 fetch/build/automated native checks pass; all seven
guest boundary checks pass and the clone was cleaned. Four arm64 maps parse
without errors and retain all known remediation findings. c8/c9 full parity
passes: 1,306 path/kind/mode entries, 1,245 exact non-Mach-O files, 13 arm64
Mach-O files with exact linked libraries.

- VM log: `/Users/bino/cartes-work/sign/4.3-5054-c9/arm64/logs/build.log`.
- Automated report: `/Users/bino/cartes-work/sign/4.3-5054-c9/arm64/reports/native-candidate.json`.
- Gate output: `work/catoastro-execution/linkmap-c9.json` (expected exit 1).
- Parity: `work/catoastro-execution/foundation-c8-c9-parity.json`.
- First complete ScanCode CI run 42505501128 passed; downloaded raw report and
  summary agree on 1,130 files, zero errors, 221 exact unapproved review findings.
- Combined local suite: 54 tests, zero skips. Combined CI run 42506452388 is
  still running; T0.6 is not merged or closed yet.

## Phase 0 completion

Fork main `a8f01adb8fb8461075385887675ff863d9fdb95e` is tree-identical to c9-tested candidate
`9d2216f84e999bd9490b97fcf97eae1108d74879`. Combined fork CI run 42506452388 passes
REUSE/compliance, both lockfiles, all three Linux AArch64 compiles and the
complete ScanCode gate. The downloaded scanner artifact confirms 1,130 files,
zero errors and exactly 221 unapproved review findings. No prior gate was relaxed.

## Native HTML work in progress

Original-parser vectors at `df0b781d` pass full fork CI run 42508918203,
including all three Linux AArch64 builds. Downloaded fixture output matches
five hrefs and one image exactly. IPro preserves entity/percent escapes
literally in HRef; the replacement preserves those callback values.

Source PR #5 adds AppKit NSTextView HTML import, private link-token routing,
content vectors and a native control test executed during the VM build.
Packaging PR #62 adds required manual detail/DSS checks, with four
red-before-green cases and 263 passing tests. The renderer is not yet accepted:
c10 failed on Cocoa binding names/types; c11 identified one remaining chart font
setting. Both are addressed in the active source branch; build/CI validation
continues in PR #5. Failed log:
`/Users/bino/cartes-work/sign/4.3-5054-c10/arm64/logs/build.log`.
No task acceptance or manual testing is claimed prematurely.

## Native HTML candidate c12

Candidate `9d85bb3d0f62747b97920516e99084b7f73648b3` passes the c12 VM build
and automated native launch/crash checks. The build also runs 37 content
vectors and 57 real AppKit control checks (five original href callbacks, one
image attachment, selection/copy, scrolling, fonts and resize).
`CATOASTRO_HTML_TEST` in the build log contains the explicit passing JSON.

All six exported arm64 maps parse with zero errors, including the two new
unshipped test programs. No map reports IPro. cdc.map has 780 objects / 71,972
symbols (baseline 796 / 74,124). The full remediation gate still exits 1 on
remaining XML/sort/edit/MySQL/SOFA units and getdss/plan404 libraries.

- VM log: `/Users/bino/cartes-work/sign/4.3-5054-c12/arm64/logs/build.log`.
- Native report: `/Users/bino/cartes-work/sign/4.3-5054-c12/arm64/reports/native-candidate.json`.
- Map output: `work/catoastro-execution/linkmap-c12.json`.
- All 263 packaging tests pass with zero skips; source CI run 42510473219 is
  still being monitored before merge. Manual tests remain unrun.

## W1 completion c13

Fork main `5806d1739646a2939e3909d4eaca21a057a79bde` is tree-identical to c13-tested
candidate `49fd85c669e510510c61ba73eedc4523545328e6`. Full fork CI 42511279265 passes;
the downloaded ScanCode artifact has 1,132 files, zero errors and unchanged 221
unapproved findings. All three Linux AArch64 binaries compile; original-parser
vectors and 37 content checks pass. c13 repeats the passing VM build, 57 AppKit
checks and native automated launch. All six maps parse without errors and no
IPro is present; the remaining Phase 1 components still fail the full map gate.

- Build log: `/Users/bino/cartes-work/sign/4.3-5054-c13/arm64/logs/build.log`.
- Native report: `/Users/bino/cartes-work/sign/4.3-5054-c13/arm64/reports/native-candidate.json`.
- Map output: `work/catoastro-execution/linkmap-c13.json`.

Next: T2.1 VO/SAMP vectors, followed by the fcl-xml port. Public TAP sample
retrieval succeeded; VizieR mirror availability is being investigated.

## VO/SAMP baseline underway

T2.1 is in source PR #6. Fixture provenance includes pinned astroquery commit
74b6cd23de2f3931498a650ff81b97bcf2818b82 (published VizieR response/BSD notice)
and a live GAVO Gaia TAP response with ESA/Gaia/DPAC credit and the official
ESA data-use statement. The test compares every VOTable column/cell and all
five real SAMP client callbacks using a socket-free transport double. The
application XML parser is unchanged. Compiled test/VM evidence is pending;
54 local compliance checks pass with zero skips. c14 is being validated.
Fork-main CI run 42512448763 for merged W1 completed successfully.

## VO/SAMP c15 baseline

Candidate `01d726092f9202d030ac69188a03837c867e5d2e` passes the VM build,
307 assertions against the unchanged VO/SAMP readers, and automated native
launch/crash checks. All seven guest boundary checks pass; clone cleaned.
Both real VOTables match every column and cell; all five SAMP notifications
produce the expected callbacks, including asynchronous image/table delivery.
The normal build also retains the 37 content / 57 AppKit HTML checks.

- Build log: `/Users/bino/cartes-work/sign/4.3-5054-c15/arm64/logs/build.log`.
- Native report: `/Users/bino/cartes-work/sign/4.3-5054-c15/arm64/reports/native-candidate.json`.
- Map output: `work/catoastro-execution/linkmap-c15.json`: seven arm64 maps,
  zero parse errors, current XML and other remediation findings still present.
- Final source CI run 42515203898 is still running before T2.1 merge.

## T2.1 baseline completion c15

Fork main `320505d7f1217d9181a5c558edca85794c0139a9` is tree-identical to tested candidate `01d726092f9202d030ac69188a03837c867e5d2e`. Fork PR #6 and full CI 42515203898 pass. Downloaded Linux evidence confirms all three ELF64/AArch64 programs and 307 VO/SAMP assertions (two service fixtures, five events). c15 VM repeats all assertions and passes automated native checks, all seven boundary checks and clone cleanup. Parser source is unchanged.

- Build log: `/Users/bino/cartes-work/sign/4.3-5054-c15/arm64/logs/build.log`.
- Native report: `/Users/bino/cartes-work/sign/4.3-5054-c15/arm64/reports/native-candidate.json`.
- Seven arm64 maps parse with zero errors; current XML and other remaining remediation findings still fail the standalone gate (`work/catoastro-execution/linkmap-c15.json`).
- 54 source compliance tests and 263 packaging tests pass with zero skips. Manual tests remain unrun.

## T2.2 validation underway

The source branch removes the destructor.de directory and ports VO/SAMP callers to FPC XMLTextReader through a new event adapter. New tests cover text/CDATA coalescing, attributes, empty elements, malformed XML, rejected DTDs and early stop. A loopback HTTP fixture exercises the real VO client download/cache/parser path in the isolated build environment. Original 307 VO/SAMP assertions remain mandatory.

Local compliance passes with 2,288 frozen unresolved REUSE entries (nine fewer); no new exception or release approval. Two generated component descriptors were regenerated from functional build settings and licensed as new contributions, rather than changing hashes of unresolved files. Source `3fba99599f0cfb9fbd41ecbda58ac8531c7e0c02` is under c16 VM and full fork CI validation; no acceptance is claimed yet.

## FPC XML candidate c18

Source `55999b1f9e1216bad9a6ffa79e5706b7c0d040ed` passes the c18 VM build/native automated checks, 307 original VO/SAMP assertions, 23 new XML assertions and six actual VO loopback HTTP download checks. Existing HTML suites also pass (37 content / 57 AppKit). All seven boundary checks pass and both disposable clones were cleaned.

Nine maps parse with zero errors and no LibXmlParser/LibXmlComps or IPro; cdc has 778 objects / 71,703 symbols. The full gate still fails remaining sort/edit/MySQL/SOFA and getdss/plan404 findings. No existing gate was relaxed. c16/c17 stale configure/program references were fixed with failing regression tests first; 58 source compliance tests and 263 packaging tests pass.

- Build log: `/Users/bino/cartes-work/sign/4.3-5054-c18/arm64/logs/build.log`.
- Native report: `/Users/bino/cartes-work/sign/4.3-5054-c18/arm64/reports/native-candidate.json`.
- Map output: `work/catoastro-execution/linkmap-c18.json`.
- Source CI 42517465942 is being monitored before merge. Manual checks remain unrun.

## W2 completion

Fork main `351cab3931a4bbe5cf885af12f7131b4aff14140` is tree-identical to the c18-tested source. Full fork CI 42517465942 passes. Downloaded ScanCode evidence confirms 1,127 files, zero errors and 217 unapproved findings (four old-parser entries removed). Downloaded Linux artifacts confirm all three ELF64/AArch64 binaries and the same 307 VO/SAMP, 23 XML and six HTTP assertions. T2.2 is accepted; remaining Phase 1 findings still fail the complete remediation gate. Packaging PR #66 pins fork main.

T3.1 tests precede its implementation: packaging PR #68 adds five red-before-green cases and passes 268 local tests; source tests currently reproduce CD-ROM build/install/UI presence, and a real DSS form loopback FITS harness is committed locally before removal. No T3.1 acceptance is claimed yet.

## Online DSS removal validation

T3.1 removes the unlicensed getdss source/plate files, build/install targets, dynamic loader, extraction, plate picker and CD-ROM settings controls. Online survey selection, HTTP/proxy/FITS handling, status view and archive options remain. A new native form test uses synthetic raw/gzip FITS bytes and recorded URL substitutions. Tests were committed before removal; five packaging cases and source build/UI cases reproduced the old behavior first.

Source `b9bd67ca` is under c21 VM/full CI validation. 72 source compliance tests and 268 packaging tests pass with zero skips; REUSE unresolved entries shrink to 2,241. c19 exposed a stale lowercase label reference; an additional failing regression test now covers it, and the reference is removed. DSS harness widget paths and explicit transport/timeout checks were completed. No T3.1 acceptance is claimed yet.

c20 compiled the application and passed all existing HTML/VO/SAMP checks, then the new DSS harness exposed a missing widget-specific printer package path. The harness now includes package outputs under `<target>/<widget>` as well as `<target>-<widget>`; c21 and full CI validate the fix.

## RealSky source-data removal c24

c23 built successfully and passed all 20 real DSS form checks (HEAD/GET, raw/gzip FITS, exact bytes and legacy offline settings). The strict native structural gate then found installed plate lists. Their source is `tools/cat/RealSky`, installed through `tools/cat.lst` and `tools/dir.lst`; no BaseData archive change was needed. All seven source files and their installation entries are now removed. A recorded predecessor path vector proves every other installation path is retained exactly. Three new cases failed before this fix.

75 source compliance tests and 268 packaging tests pass, zero skips; REUSE unresolved entries shrink to 2,232. The regenerated factual install lists have new contributor notices covering the list selection/arrangement, without granting rights over underlying data. Source `21203fe817542112e4f1487503b647ef7c31641e` is under c24 VM/full CI validation. The absence gate was not relaxed. T3.1 remains unaccepted until the final VM/native, map and CI checks pass.

Earlier c21 exposed missing relative OpenSSL framework layout in the new harness; c22 exposed its one-request fixture versus the actual client HEAD-then-GET sequence. Both harness issues are fixed, and c23 demonstrated the complete 20-check download test. All remaining owner manual tests stay unrun.

## W3 completion c24

Fork main `2f605438a1c7502c9c68f728e80e25cba0ad7292` is tree-identical to tested source `21203fe817542112e4f1487503b647ef7c31641e`. Full fork CI 42521400285 passes. Downloaded artifacts confirm cdc/varobs/catgen ELF64/AArch64, the 20 DSS form checks and all existing VO/SAMP/XML checks. ScanCode: 1,081 files, zero errors, 192 exact unapproved findings; REUSE unresolved entries: 2,232.

c24 VM build/native automation and all seven boundary checks pass; clones cleaned. Candidate has 1,251 files / 12 arm64 Mach-O files, no getdss library or RealSky directory. Ten maps parse without errors; cdc has 778 objects / 71,650 symbols. Only plan404 remains among forbidden dylib files; remaining sort/edit/MySQL/SOFA map findings still fail the full remediation gate. Manual checks stay unrun.

- Build log: `/Users/bino/cartes-work/sign/4.3-5054-c24/arm64/logs/build.log`.
- Native report: `/Users/bino/cartes-work/sign/4.3-5054-c24/arm64/reports/native-candidate.json`.
- Map output: `work/catoastro-execution/linkmap-c24.json`.
- Packaging PR #68 pins fork main; 268 local tests pass, zero skips.

Initial W4 preparation (before T4.1 implementation): 520 live-recorded Horizons numeric states across 26 epochs (1550–2650), heliocentric and geocentric ICRF/TDB, are stored with exact requests and hashes in the ignored execution workspace. A separate newly authored SPK data probe finds DE440 planetary differences below 0.000024 arcsec, but a lunar cross-version difference of 0.342 arcsec versus Horizons DE441. Default-data selection must preserve the 0.1-arcsec target; no planetary implementation or tolerance has changed yet.

### T4.1 input tooling checkpoint

- Independently recorded 520 geometric ICRF/TDB Horizons states before planetary code changes (1550–2650).
- DE440 matches planets but differs from Horizons/DE441 by up to 0.3425 arcsec for the Moon at 1550. Preserve the 0.1 arcsec criterion by bundling a DE441 subset.
- An independently parsed DE441 subset matches all 520 states to less than 9e-9 arcsec. This is a numeric-data probe, not yet the native application acceptance result.
- New strict subset/range tooling and lock integration: 48 additional tests; complete local suite 316 passed, zero skipped; lint/types/schemas pass. See `docs/provenance/spk-subsets.md`.
- NAIF-distributed parent kernels, explicit modified-kernel attribution, CALCEPH application integration, optional extended download and native/CI validation remain in progress. T4.1 is open.

### W4 / T4.1 accepted primary ephemeris

- Source [PR #9](https://github.com/pu-shd/catoastro/pull/9) merged to main `961c7ad53db4bddba6f0a6afd930b3525cfe5057`; candidate source `0df01be917785db6c4f1118e14f8f47e07af9814` has the exact same Git tree. Packaging [PR #71](https://github.com/pu-shd/celeste-archive/issues/139) and [PR #72](https://github.com/pu-shd/celeste-archive/issues/140).
- c25: repository fetch/build in the throwaway Apple Silicon VM passed all seven boundary checks; disposable clone cleaned. `./scripts/test.sh --native --version 4.3-5054-c25 --automated-only` passed; manual tests were not run.
- Native macOS and Linux both passed 520 frozen Horizons states / 8848 assertions, max error `6.07729508992174e-11` arcsec; the `0.1` arcsec threshold is unchanged. Actual `uDE` and `TPlanet` calls are covered. Two NIST SHA-256 vectors also pass.
- Bundled modified NAIF DE441 subsets cover 1550 through all of 2650. Actual installed files: 45733888 bytes / `2266d055b5fdc423619e21e366d813e4c5516dcebf3c96d60b47e7bfd19cf14b`, and 74234880 bytes / `f74ec00cbd80f877be13342762c3ec0d0321bc677baebac52e3a9186e262f584`; both match their locked recipes. Full parent hashes are authoring provenance; every fetched range and complete output is reverified.
- Solar System settings offer optional streamed download of both unmodified full NAIF DE441 parents (3.1 GiB), promoted only after their exact hashes pass. Source provenance/credits/terms: `docs/provenance/jpl-ephemerides.md` in the fork.
- [Source CI 42527897459](https://github.com/pu-shd/catoastro/actions/runs/42527897459): four jobs pass; three ELF64/AArch64 applications; 123 compliance tests / zero skips. ScanCode 1083 files / 192 existing unapproved findings / zero errors. REUSE 2231 existing unapproved exceptions, one fewer. No exception added or rehashed.
- Packaging local suite: 318 tests / zero skips, lint/types/schemas pass. Initial c25 fetch failed because the local driver dropped the configured CA-bundle path; preserving that environment path fixed verified TLS. No verification or release gate was relaxed.
- Log `/Users/bino/cartes-work/sign/4.3-5054-c25/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c25/arm64/reports/native-candidate.json`. Maps: `work/catoastro-execution/linkmap-c25.json`; 11 arm64 maps / zero parse errors. No IPro/XML; the full gate still fails known sort/edit/MySQL/SOFA and `libplan404.dylib`, assigned to later tasks.
- T4.2 preparation: 2121 independent Horizons states from 21 requests at 101 epochs over astronomical years -3000 through +3000 (including 40 fixed-seed withheld dates) are recorded locally before fitting changes.
- T5.1: separate `codex exec` spec author and independent reviewer completed; 8/8 content-boundary checks pass. Source-derived vectors are explicitly not runtime captures. No clean-room replacement implementation has started.

### W5 / T5.1 accepted original sorter baseline

- [Source PR #10](https://github.com/pu-shd/catoastro/pull/10) merged to main `6724028bbe8baf68b6a68dc7a881b9d2802e3c47`; c28 source `0a8d7f0f89768fb358bea0241a8500b39662418f` has the identical Git tree. [Packaging PR #73](https://github.com/pu-shd/celeste-archive/issues/141) pins it. Original sort component and catgen caller are unchanged from pre-recording main `961c7ad53db4bddba6f0a6afd930b3525cfe5057`.
- Separate `codex exec` spec author and copied-expression reviewer: 8/8 content checks pass. A further independent runtime-addendum review checked 783 byte/inventory/hash facts: all pass. A premature wording claim about future artifacts was corrected; historical failed CI is not accepted. Original-source process logs are not committed or supplied to the implementer.
- Frozen `tests/sort/recorded-vectors.json` records all paths, lengths and full hashes, including every empty file and exact small-file hex. All five F1–F5 manifests match in two macOS and two Linux executions. F4 verifies stable payload order across 30000 records. No output expectation was changed to obtain a pass.
- c26 failed on catgen invocation before outputs; c27 passed with `--project=PATH`. c28 adds explicit frozen-hash enforcement: 2646 assertions / ten actual catgen executions / zero failures. Repository fetch/build and automated native candidate checks pass; all seven VM boundaries pass; disposable clone cleaned. Manual checks remain unrun.
- Initial Linux run 42530378659 passed application fixtures but failed artifact upload because the uploader could not traverse the `mktemp` directory. Only that public synthetic evidence directory's mode changed. [Final CI 42532155837](https://github.com/pu-shd/catoastro/actions/runs/42532155837) passes all four jobs and artifact upload. Retrieved raw report confirms all ten runs / 2646 assertions / zero failures and exact frozen manifests.
- macOS catgen SHA-256 `f0c1b402b96390b44ab6334808284b6ae2a6655bc78418cf091a68cd0090c66d`; Linux `420762ae2686d75f6b2ba09e5bfd0bf3aa46dcf5c7e71dad489065dec8bda6f7`. Linux applications are ELF64/AArch64. Source compliance: 125 tests / zero skips; REUSE 2231 existing unapproved exceptions. ScanCode: 1083 files / 192 existing unapproved findings / zero errors. Packaging local: 318 tests / zero skips; lint/types/schemas pass.
- Log `/Users/bino/cartes-work/sign/4.3-5054-c28/arm64/logs/build.log`; native report `/Users/bino/cartes-work/sign/4.3-5054-c28/arm64/reports/native-candidate.json`; maps `work/catoastro-execution/linkmap-c28.json`: 12 arm64 maps / zero parse errors. The original sort symbols remain in this baseline, as expected; no replacement has started.
- T5.2 API preparation: another separate spec-author process clarified typed arguments/callback convention, and a separate reviewer passed 15/15 checks. That approved supplement will accompany the isolated implementation worktree after the restricted directory is deleted.
- T4.2 numeric work: independently authored SPK reader matches 2121 wide-span Horizons states. A new adaptive Chebyshev prototype meets 1 arcsec inner / 2 arcsec outer at all 2121 withheld states, max 0.049583 arcsec. The canonical 71542548-byte model covers JD 624967.5–2817152.5 with 279457 records; SHA-256 `b661ff5cedd47e2a3b88d5efcc355f58226d9b6eaa24da2bc8a02f5a64fcb042`. Full-parent and cropped-input generation produce identical bytes. This is numeric prototype evidence; native evaluator, build integration and T4.2 acceptance are pending.

### T4.2 numeric input tooling in progress

- Recorded independent wide-span Horizons vectors precede the new fitter. New own-code packaging modules implement bounded SPK reads, deterministic adaptive Chebyshev fitting, a strict canonical model reader/writer and hash-pinned numeric recipes. No plan404 implementation was consulted.
- Failing tests preceded the math, adaptive fitting, binary model, input-manifest and lock/schema changes. Local validation passes 348 tests / zero skips plus lint, types and schemas. Invalid recipes fail before network access; output hash failures preserve a prior valid output. Existing download and archive gates remain required.
- Native application evaluator and source pipeline integration are pending. T4.2 remains open; the Python prototype is not native acceptance evidence. T5.2 source PR #11 is independently undergoing CI and c29 VM validation.

### W4–W6 validation checkpoint

- [Packaging PR #74](https://github.com/pu-shd/celeste-archive/issues/142) merged after [CI 42536365065](https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42536365065) passed both jobs. All 348 packaging tests pass; no skips. Numeric recipes remain strict input/output-hash gates.
- [Source PR #12](https://github.com/pu-shd/catoastro/pull/12), source `ad6214d6`: the fork generator reproduced `b661ff5cedd47e2a3b88d5efcc355f58226d9b6eaa24da2bc8a02f5a64fcb042`, 71542548 bytes, from pinned cropped inputs. Serialized Python reader passes all 2121 Horizons positions, max 0.049583 arcsec. Native evaluator, chart/tray provider and 2121-state harness are committed for c31; acceptance pending. Source local suite 153 tests, zero skips; REUSE 2231 unchanged exceptions.
- [Source PR #11](https://github.com/pu-shd/catoastro/pull/11), c29 source `f1424350`, c30 diagnostic source `048a4858`: builds stop at unchanged F4 catalog SHA and byte checks, two failures per repeat / four total, 2646 assertions / ten executions. Comparator nine and diagnostic nine checks pass; all other fixture manifests pass twice. First F4 output record remains unsorted B001 rather than A001. Logs: `/Users/bino/cartes-work/sign/4.3-5054-c29/arm64/logs/build.log` and `/Users/bino/cartes-work/sign/4.3-5054-c30/arm64/logs/build.log`. Automated native stage was not reached.
- A fresh clean-room process is investigating scratch-name aliasing against the public pinned FPC runtime contract. No original sort source is available to that process. Full frozen manifests and assertions remain unchanged. Source local 125 tests and REUSE 2226 existing exceptions pass. CI 42536276671 was canceled by the subsequent diagnostic commit; replacement run 42536916694 is monitored.
- T6.1's second independent review found one incorrect fw0 Tag in the proposed runtime vector matrix (11 pass, one fail). That correction and previously missing TMouseUpDown coverage are in a separate spec process. Original-control runtime capture and final review remain required; T6.2 has not started.

### T8.1 owner-authorized interpretation and upstream draft

- Owner O4 already accepts the documented same-author project-wide later-version interpretation. [Memo](../provenance/indi-or-later.md) and exact hash inventory distinguish seven truncated notices from the complete program-wide grant; GPL text alone is not treated as a grant. No upstream confirmation has been received and no legal review is claimed.
- Source PR #14 corrects pu_indigui.pas metadata to the retained explicit GPL-3.0-or-later notice; its earlier packaging-added GPL-2.0-or-later tag was too broad. A failing regression preceded the correction. A separate exact-path/hash test caught the initial memo's missing pu_config_system.pas; both system units are now recorded. Original notice bodies and executable statements remain unchanged.
- [Upstream message draft](celeste-upstream-message.md) is prepared under O6 for owner review only. Nothing has been sent. Static/local source checks pass; fork CI and a later VM candidate remain required before closure.

### W4 / T4.2 accepted fitted ephemeris fallback

- [Source PR #12](https://github.com/pu-shd/catoastro/pull/12) merged to main `4f91f72e2135b514ec6ca2c6d183d9b2f976e177`, identical tree to checked source `ef8a7931`. Native c31 source `ad6214d6` differs from that tree only in two generated dependency-lock command-comment lines (`--output-file` vs `-o`); all dependency hashes, scientific data and compiled application/test code are identical. This distinction is recorded, not claimed byte-identical Git trees. [Packaging PR #76](https://github.com/pu-shd/celeste-archive/issues/144) uses immutable merged main and its live main ref.
- Own pinned generator reproduces the 71542548-byte model, SHA-256 `b661ff5cedd47e2a3b88d5efcc355f58226d9b6eaa24da2bc8a02f5a64fcb042`, from both full parents and cropped inputs. Linux Docker generation requires that same output hash. No plan404 implementation was consulted.
- c31 native fitted reader: 2121 independent Horizons states /40111 assertions, maximum 0.0495821067061753 arcsec. Actual legacy API, chart backend selection and ancient-date reselection pass. Existing primary reader: 520 states /8848 assertions, max 6.07729508992174e-11 arcsec; 0.1 arcsec requirement unchanged. Tray loads the common provider.
- Repository fetch/build and automated native candidate checks pass; installed model hash equals the pin. Seven VM boundary checks pass and the disposable build clone is cleaned. Log `/Users/bino/cartes-work/sign/4.3-5054-c31/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c31/arm64/reports/native-candidate.json`. Manual checks remain unrun.
- [Full source CI 42538240204](https://github.com/pu-shd/catoastro/actions/runs/42538240204) passes all four jobs. Three ELF64/AArch64 applications and both ephemeris harnesses pass on Linux. Source 153 tests /zero skips; REUSE 2231 existing exceptions. ScanCode 1085 files /192 existing unapproved findings /zero errors. Retrieved complete artifacts are under ignored `work/catoastro-execution/T4.2-{linux,scan,compliance}-final`.
- Packaging local 349 tests /zero skips, including first-failing missing-model regression. Native installation now requires the fitted model as well as both primary kernels. No exception was added or rehashed and no gate was relaxed. c31 maps: 13 arm64 maps /zero parse errors; the full gate still detects pending sort/edit/MySQL/SOFA and libplan404. T4.3 removes plan404 separately.

### T5.2 c32 resolution and remaining integration

- c29/c30 failures were genuine scratch-name aliasing in the independent implementation: two name-only requests could return the same unreserved path. A fresh clean-room follow-up added collision/multi-pass/cleanup regressions, then used an owned reserved directory and distinct files. Original frozen expectations remain unchanged.
- c32 source `18587e00`: all F1–F5 manifests match twice, 2646 assertions /zero failures /ten actual catgen executions; comparator 9, diagnostics 9, native external-merge 10 checks pass. Fetch/build and native automated candidate checks pass. Log `/Users/bino/cartes-work/sign/4.3-5054-c32/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c32/arm64/reports/native-candidate.json`.
- [Full CI 42537733356](https://github.com/pu-shd/catoastro/actions/runs/42537733356) passes. Retrieved Linux raw report matches every frozen full file inventory/hash exactly, 2646 checks /ten runs; all eight isolated sorter tests and ten external-merge checks pass. All three apps ELF64/AArch64. Old sorter identifiers are absent from every c32 exported map; other pending global findings remain.
- Source PR #11 merged as `d5adf77a9794c99488a12a472dd60ae3b219c9a0` after combined CI 42540791462 passed; main CI 42544997315 also passed. Combined c34 fetch/build/native automated tests pass from that exact main commit. Packaging PR #78 records the immutable pin.

### Combined c34 validation and active work

- T5.2 source PR #11 merged; c34 is built from exact fork main `d5adf77a9794c99488a12a472dd60ae3b219c9a0`. Full frozen sorter/catgen gates and both ephemeris suites pass together. Native automated report: `/Users/bino/cartes-work/sign/4.3-5054-c34/arm64/reports/native-candidate.json`; build log beside it under `logs/build.log`. Manual checks remain unrun.
- c34 link-map gate: all exported maps arm64, zero parse errors; no old sorter units. The global gate still fails remaining edit/MySQL/SOFA units and plan404 library; it is not treated as release approval. T4.3 source PR #16 removes plan404, with first-red removal regression and 155 local tests; packaging adds five first-red native exclusion tests (354 total local checks).
- T6.1 source PR #15 now includes the reviewed static API and an original-control harness covering 1695 deterministic cases, 187 direct controls and all 70 application UI roots. No frozen runtime oracle exists yet; T6.2 has not started. Original units remain unchanged. c35 is recording in the isolated VM. Earlier CI 42543588241 was superseded/canceled after integration with merged sorter main; run 42546530558 is monitored.
- T7.1 source PR #13 is integrated with current main and passes 158 local tests. c33 native SQLite harness passed 32 checks. Linux compilation previously bypassed the new harness: an explicit hook and first-red regression now require it. Eight broad detector findings caused by newly added abbreviated licensing-election comments are clarified without changing original grant bodies or license policy; CI 42546270933 is pending.
- T9.2 records the SynEdit GPL alternative from the pinned Lazarus source, retaining all original choices and notices; its first-red regression and 154 local checks pass. CI and VM validation remain pending.

### T4.3 plan404 removal validated

- Source PR #16 removes the complete unlicensed library, ABI declarations, loader and four legacy fallback branches. Existing primary and fitted ephemeris suites remain mandatory and pass. Fork CI 42546397649 passes all four jobs; local source155 tests /zero skips, REUSE2187 existing exceptions;39 deleted-file REUSE and20 ScanCode exceptions removed without additions or rehashing.
- Candidate `4.3-5054-c37` fetch/build/native automated tests pass. Log `/Users/bino/cartes-work/sign/4.3-5054-c37/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c37/arm64/reports/native-candidate.json`. No plan404 artifact exists anywhere in the app inventory; all13 exported arm64 maps parse with zero errors and no forbidden dynamic libraries. Global map gate still fails pending edit/MySQL/SOFA units.
- Packaging PR #79 changes the obsolete required-plan404 rule to an explicit rejection, with five first-failing nested library/directory regressions. Packaging354 tests pass /zero skips. Final pin uses the merged main tree, checked identical to the c37 source tree.

### T7.1 SQLite runtime and map evidence

- c38 source `863882583023be640ed82762ce5e19d5ec5ee120`, integrated with current plan404-free main, passes normal fetch/build/native automated tests. Actual TLiteDB and application TCDCdb schema, CRUD, rollback, comet, observatory and reopen checks:32 pass. No schema/migration implementation changes were made.
- Build log `/Users/bino/cartes-work/sign/4.3-5054-c38/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c38/arm64/reports/native-candidate.json`. All14 arm64 maps parse without errors; libmysql/pasmysql are absent everywhere. The global gate still fails pending edit/SOFA units.
- Retrieved source CI42546270933 Linux artifact explicitly compiles/runs tests/sqlite/vectors.pas and passes32 checks; the earlier missing-hook claim is corrected. c38's latest integration CI42547859424 passed all four jobs before source PR #13 merged; merged tree is identical to the tested c38 tree. Source160 tests/zero skips, REUSE2185 existing exceptions; no exceptions added/rehash. Packaging354 local checks pass.

### T8.1 accepted interpretation and c39

- Owner O4 accepts the documented program-wide later-version interpretation for the five INDI units and both system-configuration units. Source PR #14 and CI42547921689 pass; the original truncated notice bodies remain intact. pu_indigui's earlier inaccurate metadata is corrected to its existing explicit GPL-3.0-or-later grant.
- c39 source `42b3fe802df55e2e66f4d1221b7591bd410988b9` fetch/build/native automated tests pass. Log `/Users/bino/cartes-work/sign/4.3-5054-c39/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c39/arm64/reports/native-candidate.json`. No compiled application statements changed in this task. Merged main `b0d9b06f36b343dbc0eecd7f5fe5a33381ab6c6a` also includes the separately validated SQLite work; it is not claimed tree-identical to c39. Subsequent combined candidates and main CI remain required.
- Canonical memo and exact historical inventory are in docs/provenance/indi-or-later.*. The upstream message is drafted in docs/plans/celeste-upstream-message.md under O6; nothing was sent and no upstream confirmation or legal review is claimed. T8.2 is skipped per O4. Existing raw classifier exceptions are not rehashed or approved by this memo.

### T9.2 SynEdit election accepted

- Source PR #17 merged main `d0ce16c12bb0127ca8e011fcd419e62b2f7802cd`, checked tree-identical to c40 source `542d4914c970a2f07ceed8aa8a02a5667fdfb782`. Full CI42549172471 passes all four jobs. Source164 local checks/zero skips; REUSE2185 existing exceptions. No compiled code changed by this task.
- NOTICES.txt records the express GPL-2.0-or-later alternative and its GPL3-or-later election for the combined application. Original MPL/GPL choices, copyright and contributor notices remain available; separately licensed units retain their own grants. Provenance hashes the pinned Lazarus SynEdit unit and Contributors.txt.
- c40 normal fetch/build/native automated tests pass; log `/Users/bino/cartes-work/sign/4.3-5054-c40/arm64/logs/build.log`, report `/Users/bino/cartes-work/sign/4.3-5054-c40/arm64/reports/native-candidate.json`. Packaging354 local checks pass. Binary-distribution notice packaging remains part of the later complete-license task.

### T6–T9 checkpoint

- T6.1 separate runtime author/reviewer/correction-author/reviewer processes preserve frozen macOS JSON SHA256 `a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c`. Runtime16PASS/2FAIL/4PENDING remains historical; both specific corrections now pass,36 affected fixtures checked. Original sources remain unchanged and available only to spec/review processes. Implementation has not begun. c35/c36 native automated reports pass; c36 exported the original oracle before VM cleanup.
- Linux run42547080034 was superseded/canceled without a successful recording. Bounded run42549286032 timed out after all70 resources loaded; it is a failure, not a recording. New case/fixture progress and an asynchronous GUI exception handler provide explicit diagnostics; no oracle expectations change. Source spec branch now incorporates accepted main and preserves both SQLite and edit harness hooks.
- T8.3 CI42548431249 failed visibly; public prototype names and the explanatory bare acronym were corrected in separate focused commits after new regressions. Eight immutable primary Starlink source grants justify explicit GPL-2.0-or-later refraction metadata; no compatible-license policy change or exception rehash. c41 source `df00b546e734ce477250f97bb9e247dc8f134a78` passes VM/build/native and110 known-value checks;15 maps parse without errors and contain no SOFA helpers or MySQL/plan404 artifacts. Only old edit units remain in the global gate. Fork CI remains pending.
- T9.2 c40 source `542d4914c970a2f07ceed8aa8a02a5667fdfb782` includes accepted main plus its notice; VM/build/native pass. Log `/Users/bino/cartes-work/sign/4.3-5054-c40/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c40/arm64/reports/native-candidate.json`. T9.1 source PR #19 passes an actual-About13-check harness in c42, including visibility, bounds and language refresh, without invoking the external link. Log/report follow the same c42 paths;165 local checks pass, source CI remains pending.
- Main CI42547832829 passed for plan404 removal. Main42548931862 was canceled/superseded by accepted licensing merge;42549053700 is monitored. Newer feature runs are monitored through completion, with superseded cancellations retained as such. No manual/sign/notarize/verify/publish stage has run.

Packaging progress CI42550224627 correctly rejected a stale live-main pin after SynEdit merged. This branch inherits the reviewed d0ce16c12 main pin from PR #83; the input gate remains unchanged.

### T8.3 independent vector helpers accepted

- Source PR #18 merged main `75e8f010a36ee3ecb88d399b06f073b5cd3e4be2` after full CI42549978714 passed. c41 tested source `df00b546e734ce477250f97bb9e247dc8f134a78`; the main merge additionally contains only the already accepted SynEdit NOTICES/provenance/test files, verified by exact Git path diff. Compiled application source is identical to c41.
- c41 fetch/build/native automated tests pass;110 checked vector/matrix cases include integer products, aliases, passive quarter turns, zero/pole cases, overflow/underflow-safe normalization and composite orthogonality. Both consumers compile the independently written include; no old sofa_ identifiers remain in Pascal source. The primary/fitted scientific gates remain mandatory and pass.
- Log `/Users/bino/cartes-work/sign/4.3-5054-c41/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c41/arm64/reports/native-candidate.json`. All15 arm64 maps parse with zero errors, no forbidden dynamic libraries, and no old math/MySQL/sort/XML/IPro code. Only enhedit/enhedits remain in the full map gate.
- Earlier CI42548431249 failed on formal parameter names and a new ambiguous bare license acronym. Separate first-red regressions and focused fixes retain that history. Eight explicit primary GPL2-or-later SLALIB grants at immutable commit2a1ac7242eb2d595d7547b0329b066ea922d8bb7 support clarified refraction metadata. No license allowlist change or exception rehash. Source168 local checks/zero skips; REUSE2185 existing exceptions; packaging354 local checks pass.

### T9.1 visible Pascal Script credit accepted

- Source PR #19 merged main `285c5eeb70bfb00ecd87d221d1d0ba00d8041ed2`, tree-identical to checked source `dea479ce816aa9220f60f8c3f88541be9e9dfa49`. Full CI42551970145 and post-main CI42555948490 pass. Combined local source170 checks/zero skips; REUSE2185 existing exceptions.
- Default About tab visibly includes `made using RemObjects Pascal Script` and `https://www.remobjects.com/ps.aspx`. The actual application form harness passes13 assertions for visibility, captions, bounds, link assignment and language refresh without opening the link. Original license and authorship remain; NOTICES/provenance record the required credit.
- c46 fetch/build/native automated tests pass, together with110 vector checks and all existing scientific/component gates. Log `/Users/bino/cartes-work/sign/4.3-5054-c46/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c46/arm64/reports/native-candidate.json`. No human manual test or release stage ran.
- T6.1 c47 independently passes1695 unchanged frozen original cases, with38295 repeat/comparison checks and zero failures. Its standalone report checker explicitly rejects a1694-case incomplete report. Linux CI42556121738 passes after the harness disables unrelated resource paint callbacks; no original component or expected case changed. Linux capture review/freezing remains pending.

### T6.1 reviewed original controls accepted

- Source PR #15 merged main `ef98d4c882cde4792f6d64e7ad7014eee1e0af5d`, tree-identical to checked source `db70362921b7ed8dbc32dda1d90b54232dfd1080`. Full CI42558117202 passes all four jobs; downloaded Linux comparison artifact contains1695 cases/38295 checks/zero failures, original_recording=false, and every case matches the frozen original.
- macOS original SHA256a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c remains unchanged. Linux original SHA256d8f43e28debe30ca6eba44fcbe11dba04b4a369e660dbc72f0835bd8f5b10de2 was captured in successful CI42556121738 and matched by a second fresh process before freezing. All1695 case objects also agree across platforms. Inputs/UI manifest hashes remain frozen. Every one of70 application UI roots and187 direct controls is covered.
- Separate Linux measured-spec author/reviewer processes produce16PASS/0FAIL/0PENDING and approve the unified H1 specification. Historical failed reviews remain intact; B1 remains unapproved/unexecuted, physical keyboard/paste/IME/focus/manual cases unrun. No replacement exists or implementation attestation is claimed by T6.1.
- c48 normal frozen-comparison fetch/build/native automated tests pass;1695 cases/38295 checks/zero failures. The standalone checker rejects an incomplete1694-case report independently of GUI exit status. Log `/Users/bino/cartes-work/sign/4.3-5054-c48/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c48/arm64/reports/native-candidate.json`. Source180 local checks/zero skips; REUSE2185 existing exceptions, packaging354 checks pass.
- The complete link-map gate still fails the original enhedit/enhedits units, as required before T6.2; no map parse errors or forbidden dynamic libraries. The earlier bounded Linux timeout, c43 compile failure and c44/c45 GUI callback failures remain recorded failures. Quiescing unrelated resource paint callbacks fixes the harness without changing numeric listeners, wheel handlers, original source hashes or any expected observation. Superseded CI42557915083 is canceled; accepted final run42558117202 is green.

### T8.4 first provenance/notice correction

- Source PR #20 merged main `14cc897db6cb367b735b75e7218c0d3e58f33950`, tree-identical to c49 source `27bcab8862080f756965f09afd153c8c69c86f48`. Feature CI42559921959 passes all four jobs after integration with T6.1; earlier focused CI42558796711 also passed. Source181 local checks/zero skips; REUSE2184 existing exceptions.
- Eleven historical small-component origin records distinguish verified permissions from remaining questions. u_unzip's pinned FPC example/readme establishes the original Zlib grant; its complete notice is restored and the modified origin marked. A first-red regression verifies the full preexisting adapter body remains byte-identical. Only the resolved unzip REUSE/ScanCode exceptions were removed; no new or rehashed exception, global license policy change or algorithm rewrite.
- Synapse maintainer source exactly matches bundled tzutil, corroborating existing package BSD metadata. Existing TASS17/GUST86, VI/42 and generated wrappers retain original evidence. Broader headerless scope and unresolved grants remain T8.4 work; this partial PR does not close [Cartes #27](https://github.com/pu-shd/celeste-archive/issues/87) or claim release-wide license cleanliness.
- c49 normal fetch/build/native automated tests pass, including all frozen edit comparisons. Log `/Users/bino/cartes-work/sign/4.3-5054-c49/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c49/arm64/reports/native-candidate.json`. No manual or release stage run.

### T6.2 implementation and separate notice-integrity correction

- A fresh worktree based on accepted T6.1 main had the entire encumbered directory physically deleted and committed (`c8f30001e09b379d9c2aaff7d42ac81d2fea2753`) before a third independent codex exec process began. Its own venv is separate; the prompt supplied issue [Cartes #21](https://github.com/pu-shd/celeste-archive/issues/81), approved spec paths/public references, strict isolation and a required signed attestation. The implementation process reports initial code and integration edits, never read the encumbered implementation, and leaves a signed provenance attestation.
- Its local suite passes182 tests but correctly fails the preexisting T8.1 whole-file hash test after the two required caller import changes. A separate ws/T8.1-notice-integrity workstream preserves historical file identities and enforces exact original notice/supporting-grant hashes, with negative mutation tests. No original control/vector is restored or changed; T6.2 compilation, frozen runtime comparisons and full acceptance are still pending.

### Notice-integrity gate corrected in its own PR

- Source PR #21 merged main `a5b37ed21490c06e6657533c97c13e76a99fd6b9`, tree-identical to c50 source `2f66f661cb86f24fc90cfaeebd364a1960bf2c5a`; full CI42561195002 passes. c50 normal fetch/build/native passes, including all original frozen numeric comparisons. Separate packaging c50 pin branch is superseded by the combined accepted source pin in this PR; no additional root gate change was required.
- Historical complete file hashes are retained. The corrected gate checks exact original notice hashes for all seven O4 units, full hashes for all three supporting evidence files, exact authorized paths/owner/scanner expressions, and current source hashes at the scan boundary. Negative tests reject changed/duplicate notices, grant/owner/path/expression changes, unrelated files and post-load notice changes. Global GPL-2.0-only compatibility remains false.
- Six GNU-only detector findings are explicitly resolved with raw/effective expressions, source/notice hashes and O4 authorization in ScanCode evidence. NTP-0 in indibasedevice is preserved and remains unresolved; its existing exception is unchanged. No exception addition or rehash. Retrieved CI summary:1046files/160rawfindings/6evidencedinterpretations/154remainingexceptions/zeroerrors. Source190 local checks/zero skips. This applies the existing accepted interpretation; no upstream confirmation or new legal review is claimed.

### T6.2 clean-room numeric edits accepted

- Source PR #22 merged main `696b8929aba564b05a6a523e0da099b445ba0efe`, tree-identical to c52 source `4247d0ea89e98eaca4fe8846f693d09b12e1b59e`. Full CI42561495719 passes all four jobs. Downloaded Linux artifact explicitly passes all1695 frozen cases/38296checks/zero failures, original_recording=false; every case object equals the unchanged original oracle. All three Linux applications are ELF64/AArch64; their replacement-only map checks pass.
- Original directory was physically deleted and committed before the independent implementation process. New catoedits/cdcEdits units preserve public classes/properties, every LFM byte, input manifest and both exact original-oracle hashes. The implementer signs docs/provenance/enhedits.md and attests the spec/public-reference boundary. The orchestrator made no numeric-control implementation edits. No old unit alias or implementation is retained.
- c51 compiled the application and probe but failed before comparisons because the VM lacked the project Python environment needed by the new map helper. A separate first-red packaging regression and focused bootstrap fix create `.venv` using the VM interpreter, without pip/system installation. Bootstrap failure stops before fetched-code configuration. Source implementation/oracles are unchanged between c51 and successful c52; the failure remains recorded.
- c52 repository fetch/build/native automated tests pass:1695 cases/38296checks/zero failures and all70 application UI roots. The standalone report checker rejects incomplete counts. Log `/Users/bino/cartes-work/sign/4.3-5054-c52/arm64/logs/build.log`; report `/Users/bino/cartes-work/sign/4.3-5054-c52/arm64/reports/native-candidate.json`. Manual tests and every release stage remain unrun.
- Full configured map gate PASS:18arm64maps,zero parse errors,zero forbidden units,zero forbidden dynamic libraries. Exported JSON is retained at ignored work/catoastro-execution/linkmap-c52.json. OpenSSL/xplanet source builds and their additional map coverage remain W11 work. Source193 local checks/zero skips, REUSE2177 existing exceptions; ScanCode1043files/158rawfindings/6evidencedinterpretations/152unapprovedexceptions/zeroerrors. Packaging355 local checks/zero skips. No release-wide license-clean claim is made.

### W10/W11 active validation (no task closure yet)

- OpenSSL source PR [#23](https://github.com/pu-shd/catoastro/pull/23), packaging
  PR [#89](https://github.com/pu-shd/celeste-archive/issues/157). Original release3.5.9 tarball
  SHA256603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a.
  Reprovision completed: golden `cartes-golden-bb5b12546011626c`, log
  `/Users/bino/cartes-vm/logs/cartes-provision-bb5b12546011626c.log`; old golden
  retained. FPC3.2.3, Lazarus4.8, SDK/macOS27.2, native target macOS11.
- c53 failed because the new HTTPS probe searched the wrong Synapse directory.
  A first-red regression and focused source fix corrected the search path.
- c54 VM build and native automated tests pass. OpenSSL upstream347test files /
  4477tests pass. Actual Synapse HTTPS download:9checks/0failures, runtime
  OpenSSL3.5.9, immutable payload size/hash checked. Installed libraries match
  source-built hashes, arm64/minos11/@rpath IDs/system-only dependencies.
  Log `/Users/bino/cartes-work/sign/4.3-5054-c54/arm64/logs/build.log`;
  native report under the same version's `reports/native-candidate.json`.
- c54 expanded full map gate FAIL:371 parseable maps, eight non-UTF8 maps from
  unshipped OpenSSL internal test programs, no forbidden files/units/libraries.
  No parser relaxation or map deletion/filtering. A separate first-red packaging
  regression restricts OpenSSL map production to shared-library links, retaining
  every required shipped-library map. Candidate c55 is running that recipe.
- A provisional source bundle produced with the repository's source_archive
  function contains the original OpenSSL tarball byte-for-byte (SHA above).
  This is source-material evidence, not a signed/published release.
- Fork CI42566740381 failed downloading shellcheck-py support material (HTTP504).
  Source-fix CI42571465270 compliance/dependency-lock/scancode pass; Linux compile
  suffered the same HTTP504 and is retrying. No gate was weakened.
- Data draft [PR#24](https://github.com/pu-shd/catoastro/pull/24) independently
  inventories1,226 datasets; the c52 installed tree matches with zero missing,
  changed or extra files. Existing three DE441 permissions remain approved;
  1223entries explicitly remain NOASSERTION/pending. Strict rights mode fails.
  New pending entries/rehashes are forbidden. Existing REUSE/ScanCode and
  packaging license-review gates remain unchanged. Remaining W10 tasks are open.
- The legacy Sun archive was fetched over HTTPS and its kernel exactly matches
  c52. Packaging pin and importer validation are in progress. Existing frozen
  installer-list tests caught an attempted cleanup; original lists were restored
  without modifying those tests. No previously installed data was removed.
- No owner manual tests or sign/notarize/verify/publish stages have run.

### T11.1 source-built OpenSSL accepted

- Fork PR [#23](https://github.com/pu-shd/catoastro/pull/23) merged main
  `c8cc0d1e0685883e2fbdbce2bf6e2bfe4feb9d19`, tree-identical to the c55-tested
  source `2287b6ec317a8a41f1dbceae7881a5770d13bd26`. Full fork CI42571465270
  passes all four jobs after the recorded transient dependency-download retries.
- Candidate c55 normal repository fetch/build/native automated-only tests PASS.
  Log `/Users/bino/cartes-work/sign/4.3-5054-c55/arm64/logs/build.log`;
  automated report `/Users/bino/cartes-work/sign/4.3-5054-c55/arm64/reports/native-candidate.json`.
  Required original VM boundary checks pass; no host Keychain access.
- OpenSSL3.5.9 upstream347test files/4477tests PASS; actual HTTPS payload probe
  passes9checks/0failures and confirms the loaded runtime version. Compiled and
  installed library hashes agree. Both dylibs: arm64, minos11.0, @rpath IDs;
  crypto links only system libSystem; ssl links @rpath/libcrypto and libSystem.
- Complete configured map gate PASS24arm64maps, zero parse errors, forbidden
  units, forbidden libraries or forbidden files. Required maps now include all
  three application maps, all three C shared libraries and both OpenSSL libraries.
  Remaining xplanet/JPEG/PNG map coverage is explicitly T11.2, not claimed here.
  The failed c54 gate is retained above. Its parser was never relaxed; the producer
  fix limits OpenSSL maps to shared links. Packaging370 local checks/zero skips.
- The repository's source_archive function produced the c55 provisional source
  evidence bundle and independently re-hashed its OpenSSL member against
  SHA256603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a.
  Original source bytes/licenses are retained. Installed notice completion and
  final release-wide license review remain T13; no release approval is claimed.
- Reprovisioned golden `cartes-golden-bb5b12546011626c` is now verified by the
  passing native candidate. Toolchain status returned to verified; native recipe
  identity remains openssl-3.5.9-recipe1. No signatures, notarization, verification,
  publication, releases or owner manual tests have run.

### T10.1 dataset coverage accepted (rights review remains open)

- Fork [PR#24](https://github.com/pu-shd/catoastro/pull/24) merged main
  `10ce03c478e4c96e6c4f8e714d254e6a65b4a42d`, tree-identical to tested
  source `cc7270df9b821bf8e9cd4e477fb4e61c390ccc2b`. Full CI42573078530
  passes all four jobs; downloaded compliance/ScanCode artifacts retained.
- c56 repository fetch/build/native automated-only PASS. Log
  `/Users/bino/cartes-work/sign/4.3-5054-c56/arm64/logs/build.log`;
  report `/Users/bino/cartes-work/sign/4.3-5054-c56/arm64/reports/native-candidate.json`.
  Complete configured map gate PASS24arm64maps/zero errors or forbidden findings.
- Independently derive expected files from installer lists and archive members;
  require every dataset's path, source identity, size/hash, origin and pipeline.
  Actual c56 data/catalog tree exactly matches all1226manifest records, with zero
  additional/missing/changed data files. Four existing xplanet Mach-Os are
  explicitly native code, not excluded from both categories. Their source-build
  and extra map coverage remain T11.2.
- First-red and negative vectors reject absent manifests/undocumented files,
  duplicates, changed inputs, installed extras, unsafe paths, stale/new/rehashed
  pending entries and false arm64 exclusions. Existing frozen DSS and ephemeris
  list tests remain unchanged. Original lists and empty directories are preserved;
  ten already-missing references are frozen, must remain absent and cannot grow.
- Coverage is not rights approval: the existing three DE441 products retain their
  reviewed NAIF terms.1223legacy records are explicitly NOASSERTION/pending.
  Strict --require-approved mode FAILS as required until W10 replacements/review
  resolve them. Original packaging license-review, REUSE and ScanCode gates stay
  open. No data grant was invented and no exception was added or rehashed.
- The new nine-line GPL3 macOS wrapper replaces the unknown-license old installer;
  that resolved REUSE exception is removed. The importer validates every input
  before writing and downloads nothing. Legacy Sun input now uses a reviewed
  HTTPS/hash lock entry; its original archive is retained in prepared snapshots,
  and its kernel exactly matches c52. Remaining kernel rights review is T10.7.
- Source221local checks/zero skips, REUSE2175existing exceptions. Downloaded scan:
  1043files/158findings/6evidencedinterpretations/152unapprovedexceptions/zero errors;
  release_approved=false. Packaging371local checks/zero skips. No owner manual
  tests or release stages ran. Remaining W10 tasks are still pending.

### T11.2 implementation under native validation

- Fork draft [PR#25](https://github.com/pu-shd/catoastro/pull/25), source
  `109a0e2a` on ws/T11.2-source-xplanet. Old arm64 prebuilt bundle is gone;
  guarded installer requires three source-built native files. Existing dataset
  COPYING/rgb bytes and pending hashes are preserved; obsolete bundle README and
  bundled zlib path are removed. Current coverage1225files/1222pending rights.
- Official immutable SVN-r224 build/auxiliary inputs:233files with individual
  sizes/hashes. Reconstructed byte-preserving source tar is2242560bytes,
  SHA25661ed184b9392a56e4c66d8ab7e852d49368d0aab4bf98c815be954ce411f4701.
  This is explicitly a deterministic export, not a claimed upstream release.
  JPEG9f and libpng1.6.59 are pinned to original HTTPS release tarballs; PNG's
  hash was independently checked against its official release page. All three
  sources are retained for corresponding-source packaging. No fetched code runs
  in the operator account.
- Native recipe builds/self-tests image libraries, directly links @rpath dylibs,
  builds headless xplanet, checks arm64/minos11/dependencies (system zlib only),
  rechecks installed hashes, and requires separate renderer/JPEG/PNG maps.
  Complete required map set increases from8to11; strict parser unchanged.
- Mandatory automated renderer probes produce Earth PNG/JPEG and Moon PNG;
  each must decode to128x128 and more than16colours. Guest reports and exported
  previews are independently checked after transfer and retained outside the app.
  Missing/changed/duplicate evidence fails. These are build tests; owner manual
  candidate tests remain unrun.
- Reprovisioned via vm.sh: `cartes-golden-871eb2ec224989d3`; log
  `/Users/bino/cartes-vm/logs/cartes-provision-871eb2ec224989d3.log`.
  Old goldens retained. New full native recipe remains provisional until its
  VM build and render/map/native gates pass.
- First-red vectors cover snapshot determinism/paths/hashes/empty inventories,
  metadata, output pixels, source copying, installed-byte mismatch, all required
  maps and VM evidence export. Packaging397local tests/zero skips; fork225local
  tests/zero skips and REUSE2174existing exceptions. License notice generation
  now lists pinned source dependencies as well as any remaining prebuilt inputs;
  synthetic unknown-source and invalid-architecture blocking vectors remain.
- First fork CI42579544099 failed all three container jobs during shellcheck-py
  support-download HTTP504, before code checks. Failed jobs are retrying; no gate
  skip or dependency pin change. Native VM candidate and final CI acceptance pending.

### T11.2 first native build: configure compatibility failure

- c57 fetched/reconstructed every pinned input and built/self-tested OpenSSL,
  JPEG9f and libpng1.6.59 in the new golden. It stopped in xplanet configure:
  r224's config.guess/config.sub date from2003 and failed to identify Apple Silicon,
  producing `-apple-darwin27.2.0`. No native/render/map acceptance is claimed.
  Log `/Users/bino/cartes-work/sign/4.3-5054-c57/arm64/logs/build.log` retained.
- A separate first-red packaging regression requires both modern GNU helpers to
  be copied before xplanet configure. They come unchanged from official GNU
  Autoconf2.72 tarball1389680bytes, SHA256
  ba885c1319578d6c94d46e9b0dceb4014caafe2490e437a0dbca3f270a223f5a.
  Original r224 export remains unchanged in corresponding source; the GNU input
  is separately retained, including GPL3-or-later/configure exception notices.
  No alternate architecture, metadata relaxation or gate reduction is introduced.
- Fork CI's repeated HTTP504 support-download failures are handled separately in
  [PR#26](https://github.com/pu-shd/catoastro/pull/26). The same original
  shellcheck-py requirement/source hashes and native release hash remain mandatory;
  only the release request's query and bounded network retries change. Local
  Docker230test suite passes. Failed bootstrap-marker/mypy attempts are retained.
  Main/feature integration and full CI acceptance remain pending.

### T11.2 second configure failure and build-helper modes

- c58 passed OpenSSL, JPEG and all36libpng tests, then failed Automake
  dependency bootstrap. The deterministic SVN export preserves file bytes with
  normalized0644modes; its MKDIR_P uses install-sh directly. A first-red test
  requires the five build helpers to receive0755inside the guest before configure.
  Source archive bytes, dependency tracking and all release gates remain intact.
  Packaging397local checks pass/zero skips. Candidate c59 validates this change.
- Fork PR25 and Earth-map PR27 full CI are green. CI-support PR26 merged, and
  its main workflow42590536139 passed all jobs. Constellation retirement is
  draft PR28; its remaining CI jobs are monitored. No task acceptance is claimed
  for the still-failing native renderer build.

### T11.2 c59 builds every dependency; render probe correction

- c59 built/self-tested OpenSSL, JPEG, PNG and xplanet. All five native
  component metadata checks passed: arm64, macOS11minimum, relocatable IDs,
  approved system/native dependencies; PNG uses system zlib. Its render probe
  incorrectly supplied unsupported -map. The missing-image gate failed closed.
- First-red regression now requires per-body configuration files containing
  map=<explicit texture>, passed through supported -config. No renderer gate
  is removed or relaxed. Candidate c60 will rerun the complete VM path.
- Separate source-archive proof for c59 passes all five exact pinned original
  archives, including233byte-preserving SVN files. Native acceptance remains
  pending until exported render evidence, global maps and automated tests pass.

### W10/W11 active work and evidence (2026-11-09)

Latest fully accepted VM candidate remains **4.3-5054-c56**. No manual testing,
signing, notarization, verification or publishing has run. The VM zero-identity
boundary check remains required and allowed; there is no host Keychain blocker.

- T11.2: fork [PR25](https://github.com/pu-shd/catoastro/pull/25), packaging
  [PR93](https://github.com/pu-shd/celeste-archive/issues/160). All fork CI jobs passed.
  c59 built OpenSSL, JPEG, PNG and Xplanet; all five native components passed
  arm64/minimum-macOS11/dependency checks. Render evidence correctly failed
  because the probe used unsupported -map. A first-red regression and supported
  per-body -config correction pass all397packaging checks. Full candidate c60
  is running; renderer/global-map/native acceptance remains pending.
- c57's obsolete GNU platform helpers and c58's non-executable SVN-export
  helpers were fixed with first-red regressions. Original source archive bytes
  are preserved. A c59 corresponding-source proof verified the exact pinned
  OpenSSL/JPEG/PNG/GNU auxiliary archives and233file Xplanet SVN export.
- CI-support [fork PR26](https://github.com/pu-shd/catoastro/pull/26) merged;
  main run42590536139 passed. Same dependency versions and original hashes;
  bounded network retries and corrected generated-baseline location. This
  progress pin includes only those CI/bootstrap changes above accepted c56;
  it does not claim a new native build for that source commit.
- T10.2: [fork draft PR27](https://github.com/pu-shd/catoastro/pull/27):
  reproducible NASA BMNG July2004 Earth maps, byte-exact offline regeneration,
  explicit bounded imagery grant and credit. Combined source-built renderer
  branch passes239local checks. Final VM/native acceptance is pending.
- T10.5: [fork draft PR28](https://github.com/pu-shd/catoastro/pull/28):
  removes five undocumented installed constellation styles and three raw input
  files; preserves IAU/project default hashes and generic file picker. All CI
  jobs passed. Final VM/native acceptance is pending.
- T10.6: [fork draft PR29](https://github.com/pu-shd/catoastro/pull/29):
  removes95installed GCVS/AAVSO/VSX/LCDB samples plus one unused raw plan list;
  retains explicit user-file imports and requested LCDB downloads. Frozen
  pre-change hashes,233local checks and full fork CI passed. VM acceptance pending.
- T10.7: [fork draft PR30](https://github.com/pu-shd/catoastro/pull/30):
  original MIT/LGPL grants traced for816Breeze PNGs and544matching SVGs;
  OpenNGC/outline catalog notices added with conversion/share-alike credits and
  all57existing catalog hashes unchanged; specific archived MPC/eclipses grants
  and credits retained. Current branch235local checks pass;1228dataset records,
  347pending;751existing REUSE exceptions. Other attribution groups remain open.
- T10.4: original formats and provenance inspected. ESA's anonymous aggregate
  query hit its60second limit. The public ARI Gaia service is running the
  equivalent order-6 all-sky DR3 count query, with results/provenance to be
  recorded before regeneration. No old Milky Way files are relabeled or approved.
- T10.3: primary USGS/PDS/NASA texture research continues. No undocumented
  texture is relabeled, and no new permission claim is made.

These are work-in-progress records, not task closures. Native build logs are
retained under /Users/bino/cartes-work/sign/4.3-5054-c{57,58,59,60}/arm64/logs/build.log.

### T11.2 c60 native pass; complete-map gate rejects a GNU input

- c60 VM build and automated candidate tests pass. Exported128x128Earth
  PNG/JPEG have5530/6684colours; Moon PNG has190colours. Earth and Moon
  previews visually inspected. All five installed native components match
  their compiled SHA256 values. Manual tests remain unrun.
- Complete map check correctly failed on JPEG's original32byte libjpeg.map:
  it is a GNU version-script input, not a linker output. All other27maps passed.
  A first-red regression now requires preserving its exact pinned bytes under
  libjpeg.exports and changing both makefile references in the guest. No map
  filtering, parser relaxation or deletion of evidence is used.
- Packaging399local tests pass/zero skips. Original dependency tarballs remain
  intact in source snapshots. Candidate c61 reruns the full build/native/map path.
- Integration progress PR94 merged after both CI jobs passed. Root PR93 is
  synchronized with that integration branch; no-conflict merge restores CI on
  the next push. Fork PR25 recipe documentation is updated before c61 pinning.

### T11.2 accepted: c61 complete native dependency build

- Fork PR25 merged at `76f8d24cdec6d36557f20ca07b415b28a516d087`; complete tree is identical to tested
  `64b6ab125424ff83118fdf931527063d914e6130` (proof tree `e32aea8ee84a4052f9b532c76c486bcc8bd9aea3`).
- VM candidate **4.3-5054-c61** builds every shipped native dependency from
  pinned source. Build log: /Users/bino/cartes-work/sign/4.3-5054-c61/arm64/logs/build.log.
  Automated native report: /Users/bino/cartes-work/sign/4.3-5054-c61/arm64/reports/native-candidate.json.
  Launch and crash checks pass; manual tests remain unrun.
- Complete structural map check: **27 maps PASS**, all **11 required** output
  maps exactly once, arm64 throughout, no forbidden components/files, no errors.
  Strict parser and complete collection unchanged. JPEG's original GNU export
  input is byte-preserved as .exports with checked makefile references in the
  guest; upstream tarballs are unchanged.
- Earth PNG/JPEG and Moon PNG renders pass transferred decode/hash checks.
  Native metadata checks prove arm64/minos11/@rpath IDs/approved dependencies;
  PNG uses system zlib. Installed native hashes equal their compiled inputs.
  Earth/Moon exported previews inspected; owner candidate manual tests not run.
- Corresponding-source evidence archive rechecked exact OpenSSL3.5.9, JPEG9f,
  libpng1.6.59, GNU auxiliary2.72 tarballs and the233file Xplanet r224 export.
  No prebuilt native archive or UNRESOLVED lock marker remains.
- Source CI42596497584 all four jobs pass;235local source checks/zero skips.
  Packaging399local checks/zero skips. Root CI42596543842 passed after retrying
  a network-unreachable download failure, with original URLs/hashes unchanged.
  Golden871eb2ec224989d3/toolchain now verified. Main pin/final CI and packaging
  PR93 merge complete the task; source-main workflow is monitored separately.
- W10 data rights and T13 installed full notices remain open. This accepts the
  source build/render boundary, not a legal-release or manual-testing approval.

- T11.2 downloaded ScanCode evidence:1043files/158findings/6recorded interpretations/152existing exceptions/zero errors; release_approved=false while remaining licensing work is open.

### T10.2 Earth replacement under VM validation

- Fork draft PR27 now includes merged verified native-dependency main76f8d24c.
  Source632c2414 has239local checks/zero skips and the previous combined CI
  passed; refreshed CI is monitored. NASA BMNG July2004 base imagery is retained
  with its exact input SHA and bounded primary-source rights evidence. Offline
  regeneration produces both Earth maps byte-exactly, including in Linux CI.
- Packaging pins that stable feature head for provisional candidate c62. The full
  normal fetch/build/automated-native path uses the verified golden and source
  dependency recipe. Two approved Earth records replace the undocumented images;
  no unrelated data rights or gate is changed. Final VM/native/map and installed
  data comparisons remain pending.

### T10.2 accepted: reproducible NASA Earth replacement

- Fork PR27 merged at `158ee18882127f3d008787eb7d9b15aba5897919`; its complete tree is identical to tested
  `632c241461b987c7d460e4794faf2c3bd1039466` (tree `a5f0edde55dbe17efbe346e868a63c0d54afcf33`).
- Candidate **4.3-5054-c62** full VM build and automated-native checks PASS.
  Complete map gate:27arm64maps, all11required outputs, zero forbidden/files/errors.
  Actual installed data:1225exact manifest records, no additional/missing/changed
  files. Rights coverage remains1220pending other data; this task resolves only
  the two Earth-map inputs, without adding or rehashing any pending exception.
- NASA BMNG July2004base image retained in corresponding source; fixed Pillow13
  pipeline regenerates1024x512and4096x2048maps byte-exactly on macOS and Linux.
  Projection/north-up/longitude conventions and source-specific NASA media
  permission/credit are recorded in fork docs/provenance/earthmaps.md. Earth
  renderer preview inspected; owner manual candidate tests remain unrun.
-239fork local checks/zero skips; full fork CI42599460987 PASS.399packaging
  local checks/zero skips; initial exact-head CI42600535784 PASS. Final main-pin
  CI/packaging PR95 merge complete this task. Post-main CI is monitored.
- VM log: /Users/bino/cartes-work/sign/4.3-5054-c62/arm64/logs/build.log.
  Native report: /Users/bino/cartes-work/sign/4.3-5054-c62/arm64/reports/native-candidate.json.
  Local installed comparison and map reports retained in work/catoastro-execution.

### T10.5 accepted: constellation retirement (2026-11-09)

- Source draft PR28 includes the accepted native dependency recipe and NASA
  Earth maps. Sourcef332523d passes241local checks/zero skips and all fork CI
  jobs in42601601532. Eight recorded original source inputs are removed: five
  shipped Rey/Tirion/AstronomyMagazine styles and three raw source assets.
- IAU/project default files remain byte-identical. The generic .cln file picker
  naturally shows only the three retained bundled choices; explicit user-owned
  custom files remain supported. The obsolete Tirion filename alias is removed.
  No LFM/numeric-widget changes. Installer comparison preserves every other
  original path and ordering, subtracting only the five explicit retirements.
- Candidate 4.3-5054-c63 PASS: complete VM build and automated native launch;
  all27 link maps PASS with11 required outputs, arm64 and zero forbidden hits.
  Installed data comparison:1220 exact files, no missing/extra/hash changes;
  all three retained constellation hashes match and five retired files are absent.
  Rights review still has1215 known pending rows; no release approval is claimed.
- Fork PR28 merged as6fa28b9fe2e7f9a1c29feb3f19a227e4704aefaf, tree-identical
  to tested f332523d. Packaging PR96 pins that main commit.
  VM log: /Users/bino/cartes-work/sign/4.3-5054-c63/arm64/logs/build.log.
  Native report: /Users/bino/cartes-work/sign/4.3-5054-c63/arm64/reports/native-candidate.json.
  Map/data reports: work/catoastro-execution/T10.5-c63-{linkmaps,installed-comparison}.json.
  Owner manual tests remain unrun.

### Owner decision: W12 deferred; T12.6 moves to W13 (2026-11-09)

The owner explicitly deferred T12.1-T12.5 and T12.7 until after a complete,
working build and this handoff. Continue W10, T8.4 and W13 under the current
product name. Keep the current provisional 4.3-5054-cN version scheme because
T12.7 is deferred. Branding, draft icons/About redesign and new versioning are
not required for this run's handoff and are not technical blockers.

T12.6 remains required: add GPL section 5 modification notices and CHANGES.md as
part of W13, preserving original author/license notices. Do not resume the
deferred W12 work automatically when a candidate build passes. Finish the
remaining authorized data/licensing/release-preparation work, then write the
handoff under the existing hard limits. Owner manual testing, signing,
notarization, verification and publishing remain outside this run.

### T13.3 complete source bundle in progress

- Tests first demonstrated acceptance of an omitted compiler and duplicate archive
  members. The extended checker requires fork/Lazarus/FPC/OpenSSL/xplanet/JPEG/PNG,
  verifies nested archive hashes and required source/pipeline/input-manifest files.
- Preparation retains the locked FPC source plus original license files and emits
  a complete reviewable source archive without invoking forbidden release stages.
-403 packaging local checks PASS, zero skips. Full archive proof, packaging CI
  and subsequent complete VM/native acceptance remain required before closure.

### T10.6 accepted: variable-data retirement (2026-11-09)

Source PR29 records 96 original inputs before removing 95 installed VarObs,
AAVSO/VSX and LCDB sample files lacking redistribution grants. Missing optional
plans/catalogs fail safely; user-supplied files and explicit imports remain
supported. The original installation baseline is preserved with only the exact
100 authorized T10.5/T10.6 retirements and three new ephemeris kernels.
Candidate4.3-5054-c64 PASS: full VM build and automated native launch;27 maps,
11 required, arm64, zero forbidden hits/errors. Installed comparison1125 exact
files, no extra/missing/changed. Fork CI42607370217/42607379587 all PASS;243 local
checks/zero skips. Fork PR29 merged as672dd1bc70d237f1ea5f66ad8e974dc95f2ea1ca, tree identical
to tested1726e410. Packaging PR98 pins main;399 local checks/zero skips.
VM log: /Users/bino/cartes-work/sign/4.3-5054-c64/arm64/logs/build.log.
Native report: /Users/bino/cartes-work/sign/4.3-5054-c64/arm64/reports/native-candidate.json.
Map/data evidence: work/catoastro-execution/T10.6-c64-{linkmaps,installed-comparison}.json.
Rights still1120 known pending rows; no release-wide approval. Owner manual
tests remain excluded.

### T10.4 Gaia Milky Way and T13.3 source preparation under VM validation

- Source PR31 retains the exact Gaia DR3 order6 all-sky aggregation:49152 cells,
  1811709771 sources. Offline generator produces16635 dot records and139 closed
  contours/6137 records per catalog style. No photographic contour data reused.
- Source includes accepted c64 retirements and NASA Earth maps;249 local checks
  pass with zero skips. Guest Python3.9 compatibility was tested explicitly;
  actual gcatunit vectors validate both regenerated catalog formats in CI/VM.
- Candidate4.3-5054-c65 also exercises packaging PR99's complete source preparation,
  including locked FPC and nested source archive completeness/hash checks.
  Build/native/maps and1125-file installed comparison remain required.

### T8.4 remaining-grant blocker (2026-11-09)

The completed partial work records the exact original files and primary origins
in fork docs/provenance/small-origins.{md,json}; c49 VM/native/maps passed. The
unzip adapter's original Zlib grant was restored and Synapse tzutil corroborated.
Original author/license notices and resolved-only exception removals are retained.

Remaining acceptance cannot be claimed: the bundled2005 Bertin poly.c matches
WCSTools and nearly all2009 SCAMP tokens, but those exact versions lack an
established per-file grant. A materially changed later SCAMP file has an explicit
GPL3+ grant; it is not evidence licensing every byte of the old file. GRAPPAVar's
Marc Serrau reference permits information/data use and citation but does not
establish a software grant for the retained example-derived expression.
Historical UnitParser conditions likewise do not establish the generated
CheckLst output's redistribution scope. passpice/headerless-wrapper attribution
and generated-code scope remain recorded questions rather than invented grants.

Primary-source trace results are retained under work/catoastro-execution/T8.4-*.
No third parties were contacted, no exceptions rehashed and no gate relaxed.
The task expressly permits paper-based reimplementation only when the owner
asks; no such instruction was given. T8.4 remains open/blocked for the unresolved
grants; T13.4 must retain those release-rights blockers. Continue all independent
W10/W13 work and the allowed working-build/native path.

T13.3 implementation acceptance: candidate4.3-5054-c65 prepared archive PASS,
including9 nested snapshots with exact SHA256 checks, required compiler/source
files, data pipelines/input manifests and packaging snapshot. FPC source commit
12e49a77d1c5b801fe8e4a2f77df27aa3dce848b is included with its original licenses.
Full c65 VM build/native PASS;28 maps/11 required PASS. Local403 checks PASS,
zero skips. Proof: work/catoastro-execution/T13.3-prepared-source-proof-c65.json.
Source archive: /Users/bino/cartes-work/sign/4.3-5054-c65/arm64/prepared/cartes-du-ciel-4.3-5054-c65-source.tar.gz.
Final source-content coverage will also be checked after the T10.7 font source
lands. This does not approve unresolved licenses or complete release stages.

### T10.4 accepted and new T8.4 owner instruction (2026-11-09)

Candidate4.3-5054-c65 PASS: full VM build and automated native launch; actual
catalog reader validates139 contours/6137 records in each of two Gaia styles.
All28 maps/11 required PASS, arm64, no forbidden hits/errors. Installed1125-file
comparison exact, no missing/extra/changed. Source PR31 is merged, tree identical
to tested7648af31; packaging PR101 pins that main commit. Source249 local checks
and full fork CI42610654868/42610662776 PASS. Packaging403 checks PASS/zero skips.
VM log: /Users/bino/cartes-work/sign/4.3-5054-c65/arm64/logs/build.log.
Native report: /Users/bino/cartes-work/sign/4.3-5054-c65/arm64/reports/native-candidate.json.
Evidence: work/catoastro-execution/T10.4-c65-{linkmaps,installed-comparison}.json.

The owner now expressly authorizes replacement for T8.4 rather than waiting for
permission: remove unused poly.c or use later explicitly GPL3+ SCAMP source / a
three-process clean-room implementation; remove or replace GRAPPAVar examples
with cited public-data examples; replace the CheckLst stand-in with LCL CheckLst,
or independently implement its interface. Paper/spec-based replacement is
expressly authorized. The prior permission-wait blocker is superseded; issue27
blocked label removed. Usage trace confirms polynomial fitting is used by WCS,
GRAPPA is an optional catalog integration, and CheckLst is a Pascal Script adapter.
Record vectors first, preserve gates and provenance; use isolated spec/review/
implementation processes for any clean-room code. No owner response is awaited.

### T10.3 complete planetary texture VM validation in progress

Source PR32 includes accepted Gaia/c64 data plus34 per-texture licenses, credits,
pinned inputs and output hashes;33 JPEGs regenerated and HST OPAL Jupiter kept
byte-identical. Existing dimensions and the distinct solar-disk/ring formats are
preserved.252 source local checks PASS/zero skips; original vectors recorded first.
Packaging PR102 strengthens the native gate from3 to37 mandatory previews:
all34 files plus the original Earth PNG/JPEG and Moon PNG probes. Each exported
preview hash and decoded bitmap is independently rechecked.404 local checks PASS.
Candidate4.3-5054-c66 runs the full VM/native/render/map/data path; acceptance
requires every preview plus1125-file installed comparison and subsequent inspection.

### T10.3 full texture render gate: c66 rejected; c67 correction

Candidate c66 correctly failed the unchanged >16-colour image-content gate on
Callisto. A separate boundary-checked VM repeated that failure with the original
longitude-zero scene, then rendered all32 spherical texture maps successfully
using a fixed local-noon view (Callisto142 colours). Xplanet documents localtime
as the observer longitude relative to the Sun. Extra texture probes now use
localtime12; the original Earth PNG/JPEG and Moon probes retain their exact
scene. All37 mandatory previews, hashes, dimensions and content checks remain.
A new regression test failed before this scene correction. Full c67 validation
remains required. Debug evidence: work/catoastro-execution/T10.3-render-debug*.

### T8.4 authorized replacements: original evidence recorded

The optional GRAPPAVar integration is retired in a focused source commit, after
recording its original seven source paths/hashes and catalog semantics. Normal
Gaia stars and explicit user data are preserved. WCS uses Bertin poly.c, so it
was replaced with SCAMP d064c2fc's explicitly GPL3-or-later poly.c/poly.h, retaining
all original notices and the exact public source bodies. All462 frozen original
scalar observations (degrees1..9,144-point WCS grids) match in isolated ARM64
GCC14.2.0 Docker; full VM/CI acceptance is still required.

Separate CheckLst spec and independent review processes completed. Original
adapter observations are now frozen before an implementation process starts:
100 cases,64 compiler successes and36 rejections, repeated in two VM processes;
all eight native property registrations, both methods and event bindings were
also directly observed in both Cocoa handle states with byte-identical repeats.
The pinned Pascal Script native-call bridge is unsupported on arm64, so script
execute=false is explicitly retained as a limitation, never credited as success.
Cocoa's original realized Header/ItemEnabled writes are ignored; recordings
preserve actual native behavior. A second review covers this observation appendix.
No replacement adapter has been written by the orchestrator.

Source evidence: docs/provenance/{grappa-retirement,poly}.md,
docs/specs/checklst{,-review}.md and tests/{poly,checklst}/.
Local evidence: work/catoastro-execution/T8.4-poly-actual-import-comparison-fullheaders.log
and T8.4-checklst-original-{driver,vm}-attempt6.log. Issue27 remains in progress,
not permission-blocked. No existing gate or pending exception is relaxed.

T10.3 full candidate c66 was rejected by the image-content gate on a blank
Callisto scene. A boundary-checked VM reproduced it; all32 spherical textures
pass the unchanged content gate from a fixed illuminated local-noon view.
Packaging PR102 preserves the original three scenes and all37 required previews;
404 local checks and exact-head CI42631957959 pass. Full c67 VM validation runs.

### T10.3 accepted: all bundled planetary textures sourced and rendered

Candidate4.3-5054-c67 PASS: full VM build and automated-native launch; all37
mandatory previews pass exact hash/decode/dimension/content checks. All28 maps
and11required outputs PASS, arm64 and zero forbidden hits/errors. Installed
1125-file comparison exact, no missing/extra/changed files;1080 unrelated rights
rows remain pending. All34 planetary JPGs have bounded provenance;33 are
regenerated reproducibly, Jupiter remains byte-identical with its HST credit.
Fork PR32 merged asfc2ca91cdc770882ef9a93dba3907310d4c94845, tree-identical to tested6068067d.
Fork CI42614929439 all PASS;252 local checks/zero skips. Packaging404 local
checks/zero skips and exact-head CI42631957959 PASS before main pin.
VM log: /Users/bino/cartes-work/sign/4.3-5054-c67/arm64/logs/build.log.
Native report: /Users/bino/cartes-work/sign/4.3-5054-c67/arm64/reports/native-candidate.json.
Evidence: work/catoastro-execution/T10.3-c67-{linkmaps,installed-comparison}.json
and T10.3-main-tree-proof.json. Source-main and final packaging CI are monitored.
No manual candidate tests, signing, notarization or publication performed.

### T8.4 replacements complete locally; combined application validation c69

Fork PR33 now includes the tested W10 credit/source branch and all accepted data
replacements.276 local source checks/zero skips;1127 installed manifest records,
186 known pending rights and561 global REUSE exceptions remain explicitly visible.
GRAPPAVar integration is retired; the map gate now rejects its unit objects and
symbols. Original462 polynomial observations match the licensed SCAMP source in
ARM64 Docker and AppleClang VM runs at unchanged nine-place precision. Separate
compiler-specific original fixtures avoid three cross-platform rounding ties.
The independent CheckLst adapter matches both original VM fixtures exactly;
normal builds now require its compiler/native-binding comparisons. The existing
arm64 Pascal Script native-call limitation remains recorded, never credited as
success. Owner W12 deferral remains in effect.

Two project integration wrapper notices use the maintainer's explicit published
GPL2-or-later software grant plus bounded authorship/role evidence; all original
code bytes are retained. The SCAMP scanner overlap is interpreted only for the
two exact full source hashes and exact raw scanner expression, while requiring
the explicit GPL3 choice to remain permitted. Changed inputs/policy are rejected.
Neither the allowlist nor a pending exception was expanded. Both refreshed
pre-integration fork CI42639411061/42639425139 passed all four jobs.

Candidate4.3-5054-c69 exercises the complete combined application in the normal
VM build and automated-native path, including all37 renderer probes. Exact-head
integration CI and full VM/map/data acceptance remain required before merge.
W10 credits candidate c68 is independently in flight; neither source PR is
merged before its required acceptance evidence.

### T10.7 complete credit inventory and preferred font source under validation

Fork PR30 now includes all accepted W10 data replacements through c67. The
complete installed credit test covers Gaia/DPAC/CDS, OpenNGC/DSoutlines, NASA/JPL,
IERS/USNO/BIPM, MPC/eclipses, themes and retained fonts. Two mandatory installed
OpenNGC/DSoutlines notice files are included. The unchanged FreeMono Bold font
is traced to Debian20120503-4; its preferred SFD source, generation/package rules,
GPL3 and Font-exception2.0 text are retained in corresponding source. Full font
hash is unchanged; provenance comparison normalizes only historical head dates
and checksums, never glyphs or metrics.

Combined source259 local checks/zero skips;1127 installed records,186 still
pending rights. No pending hash was rebaselined. Fork CI is monitored; provisional
candidate4.3-5054-c68 will exercise the complete normal VM/native/map/data path
once exact-head fork checks pass. Source archive coverage is rechecked with
the preferred font sources. This establishes credits, not approval of unknown
redistribution grants. Owner W12 deferral and provisional naming remain in force.

### T10.7 accepted: complete required credits and preferred font sources

Candidate4.3-5054-c68 full VM build and automated-native PASS. All28 maps and
11required outputs PASS, arm64 and zero forbidden hits/errors. All37 image
previews pass. Installed1127-file comparison is exact, including both mandatory
catalog NOTICE.txt files. FreeMono Bold full SHA remains unchanged.
Fork PR30 merged asd499ca413b989e50130db7578112cdaae525fa98, tree-identical to tested24895a6d.
Fork CI42636048023 all PASS;259 local source checks/zero skips. Packaging404
local checks/zero skips and CI42636792555 PASS before the final main pin.

Corresponding-source proof covers9 complete nested components and47 exact
pipeline/input/license files, including FreeMono preferred SFD/Makefiles and
Debian rules, all34 planetary inputs, Earth input and Gaia density source.
Proof: work/catoastro-execution/T13.3-c68-preferred-source-proof.json.
Build log: /Users/bino/cartes-work/sign/4.3-5054-c68/arm64/logs/build.log.
Native report: /Users/bino/cartes-work/sign/4.3-5054-c68/arm64/reports/native-candidate.json.
Map/data/tree proofs: work/catoastro-execution/T10.7-c68-{linkmaps,installed-comparison}.json
and T10.7-main-tree-proof.json.186 data-rights rows and global source exceptions
remain visible for T13.4; credits do not imply permission. Full installed legal
outputs remain T13.1. Owner manual testing and release stages remain unrun.

### T8.4 accepted: authorized replacements and bounded source grants

Candidate4.3-5054-c69 full VM build and automated-native PASS. All31 maps and
11required outputs PASS, arm64, zero forbidden hits/errors. The strengthened
GRAPPAVar gate rejects the actual older c68 map as a negative control and accepts
the complete c69 map set. Installed1127 files match exactly;37 renderer probes
pass. Actual VM build logs show462 polynomial observations PASS and exact
CheckLst original-fixture/native-binding comparisons PASS. Existing unsupported
arm64 Pascal Script native calls remain an explicit limitation, not a pass.

Fork PR33 merged asd62698825a0350be785d6fc4616e6b85b95ff7cd, tree-identical to tested e1379fc9.
Fork CI42641704935 all four jobs PASS;276 source local checks/zero skips.
Packaging406 local checks/zero skips; pre-main-pin CI42641816202 PASS.
Build log: /Users/bino/cartes-work/sign/4.3-5054-c69/arm64/logs/build.log.
Native report: /Users/bino/cartes-work/sign/4.3-5054-c69/arm64/reports/native-candidate.json.
Evidence: work/catoastro-execution/T8.4-c69-{linkmaps,installed-comparison}.json,
T8.4-c68-retired-unit-negative-control.json and T8.4-main-tree-proof.json.
Source/final packaging CI is monitored. Global561 REUSE/147 ScanCode exceptions
and186 pending data rows remain visible for W13; no release approval is implied.

### Owner review follow-up105 remains required before texture-rights approval

The texture merge missed review comment6739117418, now tracked in issue105.
Before T13.4 approves those rows, retain verbatim JPL/NASA policies with retrieval
date/page SHA, record per-product ownership evidence for the applicable images,
and test exact credit propagation into generated NOTICES in T13.1. The owner
explicitly states this does not block the current build. It remains open work
and is not waived by c67/c68/c69 acceptance. W12 remains deferred; proceed W13
with T12.6 modification notices, legal assets, SBOM and source/rights gates.

### W13 active: source grants, modification notices and installed legal assets

Owner W12 deferral remains in force: T12.1–T12.5/T12.7 await a complete working
build/handoff; T12.6 is retained in W13. Product name and provisional versions
remain unchanged. The accepted c69 candidate is still the latest native PASS.

Fork PR34 retains full JPL/NASA policy text and per-product ownership evidence;
all four CI jobs PASS at72f422af. Issue105 remains open until exact generated
credits and the next native build are proved. Fork PR35 resolves six exact source
grant classifications already elected in the plan and retains NTP-0 terms under
the existing O4 record. Seven exceptions are removed, none added or rehashed.
280 local checks/zero skips; fork CI is monitored.

Fork PR36 implements T12.6 with CHANGES.md, dated notices and a pinned original
3460-file Git inventory/checker. Exact O4 evidence and serialized/binary data use
co-located legal companions preserving bytes and existing licensing metadata.
The isolated CheckLst implementer signed a metadata-only amendment; original
implementation body SHAa68d8818 remains unchanged.285 local checks/zero skips.
Normal fetch/build/native candidate4.3-5054-c70 is in progress; acceptance pending.

Packaging T13.1 installs full LICENSES/generated NOTICES before sealing, retains
full FPC/Lazarus/native notices, and generates a reproducible legal asset archive.
All34 reviewed texture credit lines must match exactly, covering owner issue105.
415 local checks/zero skips. CI, real native build and unsigned DMG inspection
remain pending. T13.2 SBOM, strengthened T13.3 source coverage and T13.4 global
rights review remain active work. Existing561 REUSE and186 pending data findings
remain visible; no global rights clearance or release readiness is claimed.

### T13.2 prepared: validated SPDX2.3 candidate/final inventories

The new SBOM generator consumes locks, installed file hashes, per-data review
and complete passing arm64 link maps. Full referenced LicenseRef texts are
embedded; unresolved rights retain NOASSERTION. The official unmodified SPDX2.3
schema is pinned to aadf3b0b8dbbabdb4d880b0fc714255fea436ff7 and SHA239208b7.
416 local checks/zero skips. Future final assembly regenerates hashes from the
stapled tree and includes SBOM/legal archive in checksums/assets; no release-stage
commands were run. Real VM/native acceptance and exact-head CI remain pending.

T13.1 actual c70 prepared-source collector proof:61 exact files,1,448,910bytes,
all34 texture credits. Full Apache2 text comes from pinned OpenSSL LICENSE.txt.
RootPR107 exact9b4758d CI42658134183 all PASS. ForkPR35/PR36 all four jobs PASS;
c70 normal build continues. These are progress results, not global rights approval.

### T12.6 accepted: dated notices and unchanged grant evidence

Candidate4.3-5054-c70 full VM build and automated-native PASS. All31 maps and
11required outputs PASS, arm64, zero forbidden hits/errors.37 renderer previews
PASS; installed1127 data files match exactly. No data/exception hash changed.
ForkPR34/35/36 all four CI jobs PASS; merged mainbc5e085c61900d4548abb361ed8d6c6b4f29f3f2
is tree-identical to testeddebf15eb. Source285 local checks/zero skips.
CHANGES.md and dated notices cover every changed original file against the frozen
3460-file inventory. Co-located legal companions preserve binary/serialized data
and exact O4 evidence; independent CheckLst body hash remains unchanged.

Build log: /Users/bino/cartes-work/sign/4.3-5054-c70/arm64/logs/build.log.
Native report: /Users/bino/cartes-work/sign/4.3-5054-c70/arm64/reports/native-candidate.json.
Proofs: work/catoastro-execution/T12.6-c70-{linkmaps,installed-comparison}.json
and T12.6-main-tree-proof.json. Root packaging406 local checks/zero skips.
Issue105 policy/per-product evidence is merged, but generated credits/native legal
outputs remain required in T13.1. W12rebranding remains deferred. W13 global
rights review/SBOM/installed legal outputs continue; no release approval is implied.
### T13.3 strengthened: mandatory preferred regeneration inputs

422 local checks/zero skips. Five missing Gaia/planet/font input regressions and
an empty compiler-source regression fail against the previous gate. The complete
source gate now requires54 nonempty SkyChart source/provenance/input files and
eight explicit source components (nine complete components remain bundled).
Actual c70 complete source archive passes this stronger gate. Proof:
work/catoastro-execution/T13.3-c70-strengthened-source-proof.log.
Final combined VM/native/source/SBOM/legal outputs remain next; no owner release
stage was run. T13.4 unresolved rights remain explicit and under active review.

### W13 combined c71 validation and exact published library-grant correction

Candidate4.3-5054-c71 full normal VM build and automated-native PASS from actual
forkmainbc5e085c. Installed legal inventory59 LICENSES files plus NOTICES/CHANGES
passes byte-for-byte; all34 exact texture credits are generated. SPDX2.3 schema
and semantic validation PASS:1214 regular files/13 packages. The complete source
archive passes the54-file/eight-required-component gate. An unsigned local DMG
was created/mounted read-only and contains exactly the same legal files/credits.
Proof: work/catoastro-execution/T13.1-c71-unsigned-dmg-proof.json. No owner release
stage was run. Final acceptance follows the corrected published BGRA grant below.

SourcePR37 resolves61 explicit CALCEPH/HEALPix classifier overlaps. SourcePR38
corrects BGRABitmap11.6.6 to its exact published LGPL3/independent-module grant,
retaining both complete author texts and original BSD2 terms. All178 pre-change
files reconstruct byte for byte after undoing only SPDX/date metadata; no program
body change. All four jobs on both source PRs PASS;289 local checks/zero skips.
Merged forkmain1f28aad2c97a0924847c42975f8f571834ad81cf is tree-identical to reviewed323b821f.
ScanCode known exceptions fall140→79→62, without baseline rehash/additions.
Source561 REUSE and186 pending data rows remain visible. Root423 local checks
now require the actual BGRA grant, FSFULLRWD, BSD2 and original Joe Drago credit.
The next main build is4.3-5054-c72; final acceptance remains pending.

### T13.4 blocked: default-star redistribution approval remains unestablished

The actual shipped XHIP/Gaia default-star inputs explicitly include I/239Hipparcos
and V/137XHIP. ESA's current primary Hipparcos/Tycho page labels those catalogs
CC BY-NC3.0 IGO; no unrestricted redistribution grant is established. The primary
page/date/SHA and exact converter-input trace are recorded in
[the catalog review](../provenance/catalog-license-review.md). CDS primary/mirror
retrieval attempts timed out and supplied no alternative positive grant. No
third-party contacts were made, and no default-star functionality was removed.

This prevents closing the global review under the existing plan. Application
review also retains the62 known ScanCode/561 REUSE findings; other186 data rows
are not silently approved. Component OpenSSL/xplanet/font/source/notices evidence
is updated, and FPC/LCL notes no longer claim a blanket lack of source obligations.
The public-release clearance gate stays closed. Complete the remaining independent
W13 output/native evidence and drafts, then hand off the tested candidate and
these blockers. Owner W12 deferral and excluded release stages remain unchanged.


### Owner deferral and future name (2026-11-09)

The owner selected **Celeste** as the future product name in [Cartes #112](https://github.com/pu-shd/celeste-archive/issues/115) and PR #111.
W12 remains deferred until after the current build/handoff: T12.1–T12.5, T12.7
and T12.8, including icons, About text, versioning, repository/identifier renames
and reviewed updates to T12.6 contributor notices. Current product names,
catoastro identifiers and historical hashed provenance remain intact. T12.6
modification notices were completed within W13. O9 (whether to rename the
packaging repository) remains owner-only. No rename is performed in this run.

### Existing upstream profile startup ([Cartes #114](https://github.com/pu-shd/celeste-archive/issues/116), in progress)

A clean-image VM clone ran the retained c2 upstream candidate to create a genuine
nonempty database, then ran c71 without an INI. Default and verbose launches
survived 20 seconds; the reported owner exit has not been reproduced. No host
profile was accessed. Source PR pu-shd/catoastro#39 adds startup-phase/exit
tracing; native FPC vectors pass for normal completion and early Halt(17).
Packaging now stamps the provisional revision from the locked source identity
and requires `launch.with_existing_upstream_profile` using a byte-pinned retained
baseline in a clean VM. The new probe passes on c71. Local checks: 435 tests,
no skips. Final merged-source VM build and owner symptom resolution are pending;
[Cartes #114](https://github.com/pu-shd/celeste-archive/issues/116) remains open. No speculative cause or successful fix is claimed.


### W13 licence review limitation (T13.4)

[Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) is explicitly blocked. PR #113 preserves the actual BGRABitmap 11.6.6 grant
and the independent module exception, plus libavif credit. Source [Cartes #37](https://github.com/pu-shd/celeste-archive/issues/97)/#38 reduce
ScanCode exceptions from 140 to 62 without adding exceptions or rehashing baseline
findings. Remaining REUSE/data inventories are 561/186. ESA's primary catalogue
page states CC BY-NC 3.0 IGO for Hipparcos/Tycho; the XHIP recipe incorporates
I/239 hip_main. An unrestricted redistribution grant for this input has not
been established. The retrieval and recipe hashes are preserved in
`docs/provenance/catalog-license-review.{md,json}`. Further CDS requests timed
out. The app/base review item and publish gate remain open; independent build,
packaging and startup work continues. No third party was contacted.

Owner-review release notes and an **unsent** upstream message are now drafted
in `docs/plans/celeste-release-notes.md` and `celeste-upstream-message.md`.
They identify Celeste as the future name and retain current identifiers.
Icons and About implementation remain in the explicitly deferred W12 work.


### Startup gates accepted; guest revision transport correction

Source [Cartes #39](https://github.com/pu-shd/celeste-archive/issues/99) merged as `2f412ffb4cf675cf170b5512eaf0229912e30fd1` after all four
jobs passed (42676035011); its main workflow 42677918988 also passed. Packaging
#115 merged after CI 42679339816 passed. Local checks: 436 tests, no skips.
The automated-only candidate path now fails on any failed automated check,
including crash evidence, and requires all three automated checks; failed
reports are retained. A crash regression failed before this correction.

The c72 fetch was interrupted before compilation after review found that the
new revision writer fed stdin to SSH's default `-n` invocation. A separate
regression reproduces this transport mistake. The correction sends the text
as an explicitly quoted guest argv value to a fixed Python writer, which
reads it back and emits an explicit success message. Guest SSH's default
stdin restriction remains intact. A fresh correction version will be used
for the full build. No build/native success is claimed for c72.


### Owner catalogue decision queued after handoff ([Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117))

The owner explicitly queued T10.8 after this run's handoff and prohibited
starting it beforehand. Its scope is a reproducible free Gaia DR3 default
catalogue with a compatible bright-star supplement, plus a user-accepted,
checksum-pinned download/conversion of Hipparcos/XHIP from its original source
inside the private user directory. The future acceptance excludes NC data from
all shipped assets and requires recorded vectors and native flows. No T10.8
implementation has started. Current catalogue rights remain unapproved in [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109).

### c73 HTTPS rejection and c74 recovery

c73 failed the unchanged native HTTPS gate after three HTTP500 responses.
The exact original payload then passed all nine native checks twice in a
separate build VM; an HTTP/1.0 probe returned200. No source, expected hash or
retry bound changed. A fresh c74 run followed. Its initial preparation failed
on an Autoconf TLS handshake timeout; the exact original archive was reused
from c73's cache only after its locked SHA256 matched. A retry encountered host
SSH authentication failure; agent-only host SSH confirmed the unchanged fork
commit and preparation subsequently passed. Guest credentials, environment and
all checksum gates remain unchanged. c74 VM compilation and all three automated native checks subsequently passed.


### Final c74 artifact acceptance and handoff

Normal fetch/build/automated-native all PASS on source main2f412ffb4cf675cf170b5512eaf0229912e30fd1,
packaging2ae05a13818dbdfe503a3629d1b34a9927482776. The existing-profile check logs
`4.3-5054-c74 g2f412ffb4cf6`.31 arm64 maps/11 required outputs pass with no
forbidden findings/errors;37 renders and1127 data identities pass.61 license
files plus NOTICES/CHANGES and34 exact texture credits pass in the installed tree
and mounted unsigned DMG. SPDX2.3 covers1216 files/13 packages; source archive
has9 complete components and the exact new startup unit. Final proof:
`work/catoastro-execution/4.3-5054-c74-candidate-proof.json`.

Main-source scanner artifacts: REUSE3551files/561exceptions; ScanCode1060files/
316raw findings/254 documented interpretations/62exceptions; data1127files/
186pending; all errors empty and release_approved=false. Application/libraries
and base-data review items remain open. [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) stays blocked, [Cartes #47](https://github.com/pu-shd/celeste-archive/issues/107) stays open for
owner release attachment, [Cartes #114](https://github.com/pu-shd/celeste-archive/issues/116) stays open for manual retest. W12 and [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) are
explicitly deferred; manual/sign/notary/verify/publish remain owner-only.

See `docs/plans/celeste-handoff-c74.md` for complete evidence, draft links and exact
owner commands. No release, third-party contact or forbidden stage occurred.


### Owner authorization for the next run (2026-11-09)

The owner lifted W12, cleared O2, authorized the fork repo rename to celeste,
and kept cartes unchanged (O9). Rename the packaging integration branch and
milestone last in T12.8. [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113) must pass a complete VM/native run first. Icon and
release-note/DMG README outputs are drafts for owner review. A single branding
unit and translation overlays minimize future upstream merge costs; preserve
T12.6 notices/CHANGES and guard the upstream-file footprint with an allowlist.
The final report is celeste-handoff.md. No forbidden release stage is allowed.


### Upstream4.3-5056 accepted in the fork; full VM gate pending

Source PR40 headc1c0fe1bb038288e66f23a2996a5714e9c92b0bd passed all four jobs
(CI42701056962) and merged as307eb96dd4224264472e0098bdce9d66f0500dfc, with an identical tree.
The peeled upstream commit96b9810c is an ancestor. Native25-case URL regression
vectors pass after recording13 expected baseline failures. Source293 local
checks pass; no clean-room/frozen/rights exception changes occurred.
Packaging now pins4.3-5056 and the actual merged fork commit. The next build is
4.3-5056-c1 provisional. No rebrand starts before its complete VM/native pass.


### [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113) full-build retry; branding boundary preserved

Source PR40 merged as307eb96dd4224264472e0098bdce9d66f0500dfc; post-main CI
42704390034 passed. Root PR121 merged as a8e6dbbd2958be5e89616ba390209d604acc042c
following CI42704790715. Root448 and source293 local checks passed with zero skips.

The normal4.3-5056-c1 VM build failed the unchanged pinned HTTPS gate after three
HTTP500 responses. The exact original probe then passed twice in a fresh VM,
9checks/0failures each, and independent curl returned200. No URL, expected hash,
retry bound or gate changed. Evidence: `work/catoastro-execution/92-https-preflight-{1,2}.log`
and `92-https-preflight-results.json`; failed normal log:
`/Users/bino/cartes-work/sign/4.3-5056-c1/arm64/logs/build.log`.
The full normal fetch/build/automated-native retry is4.3-5056-c2 and remains in
progress. No rebrand edits are permitted before it passes.

The read-only prebrand inventory contains all3460 files in upstream/4.3-5056,
with both upstream and accepted prebrand fork blob identities/modes:472 already
modified files and239 previously retired files. This distinguishes the coming
branding footprint from earlier remediation and detects unexpected resurrection.
Inventory SHA256:0f7610075819f0615c960ca9163a1ff95dc3032f47f04acfc5481f57d346110b.
The forthcoming gate must report every changed upstream file and require an
explicit allowlist. T12.6 notices and CHANGES.md remain frozen during rebranding;
the canonical branding unit owns product identity, and translation overlays keep
upstream PO bytes intact. New upstream merges must preserve this approach.

T10.8 read-only research retrieved62723 Gaia DR3 rows with G<=8 from ESA and8404
BSC5P rows with V<=6.5 from NASA HEASARC. Preliminary epoch2000 spatial comparison
flags73 candidates beyond30arcsec (72 beyond60arcsec). These are candidates for
further unrestricted Gaia cone and multiple-star checks, not an approved/shipped
supplement. Hosting at NASA does not make the Yale BSC5 compilation government
public-domain work. Only confirmed missing-star factual rows may be selected.
No catalog implementation or new shipped data has been committed.


### [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113) accepted before rebranding

4.3-5056-c2 normal fetch, complete VM build and all three automated native checks
PASS on fork307eb96dd4224264472e0098bdce9d66f0500dfc and packaging
a8e6dbbd2958be5e89616ba390209d604acc042c. The existing-profile trace is
`4.3-5056-c2 g307eb96dd422`. All31 arm64 maps/11required outputs pass without
forbidden findings/errors.25 actual-code URL vectors,4477 OpenSSL tests,37renders,
1127 exact data identities,61 legal files/34 credits, SPDX2.3 (1216files/13packages)
and9 complete source components pass. The mounted unsigned local DMG has the
same exact legal assets; no excluded release stage was run.

Build log: `/Users/bino/cartes-work/sign/4.3-5056-c2/arm64/logs/build.log`.
Automated report: `/Users/bino/cartes-work/sign/4.3-5056-c2/arm64/reports/native-candidate.json`.
Proof: `work/catoastro-execution/4.3-5056-c2-candidate-proof.json`.
Source archive SHA256:7cff6f146e3a966cbe7cb661c9661cc5fc4778bb65f8b1c94306cc0416d97672.
Source and packaging CI remain green. The186 pending data-rights findings remain
explicit. Issue92 is closed; T12.8 may now proceed. W15/#120 stays queued after
this run. Owner issue122 HTTPS resilience is required before the final handoff;
its separate test-first branch does not alter this accepted build.


### T12.8 in progress: metadata first, frozen evidence retained

The accepted c2 gate permits this work. Test-first repository/CI identity checks
fail on the old lock and project name. The new branding-footprint gate also has
recorded first-red and positive/negative tests: unexpected edits/resurrections,
stale allowlist entries, changed upstream PO files and frozen notices fail.
The pinned inventory SHA256 is32fa60938987c3c186d904bd0e726e0dc91362d6350ec15e0eed703413a36502
(including the notice freeze). Only skychart/Makefile.in is currently allowlisted
for build-environment plumbing. Root448 and source299 local checks pass with no
skips; all95 dependency records are unchanged except the local project name.

The c74 handoff is preserved byte for byte as celeste-handoff-c74.md; this
run's final handoff will be celeste-handoff.md. Historical contributor/date
notices, fixed scientific-format IDs, original recorder commands and clean-room
markers remain under their original spelling. The source mapping note records
these distinctions; no implementation attestation or exception hash is rewritten.
Repository rename, deploy-key/secret transition, CI, c3 VM/native, and finally
branch/milestone/label rename remain required before T12.8 acceptance.


### T12.8 fork metadata accepted in CI; c3 gate next

The private fork is now pu-shd/celeste; main/history remain intact. Agent-only
old/new Git URLs resolve to the same commit with host Keychain access disabled.
New read-only deploy key and CELESTE_SOURCE_SSH_KEY are installed; Root PR124
passed both jobs using the new secret. Old credential retirement waits for full
acceptance. Source PR41 head6ab39c9579e8122545574fe25aadbf3a986d80f1 passes all four
jobs (42721813542), then merged as7d8a858eec01fabf37d10655c65d5311bbcba705, tree-identical. Root now pins that
actual main.302 source/448 packaging local checks pass, zero skips. Dependency
export command headers and a missed sorter test-launcher environment reference
were corrected after CI failures, with a new positive/negative mocked launcher
regression; sorter implementation, original vectors and attestation are unchanged.

The normal4.3-5056-c3 VM/native run follows packaging CI/merge. Branch, milestone
and label rename remain the last metadata step. No product UI/runtime branding
or excluded owner release stage has been performed. [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113) acceptance was merged
separately in Root PR125 (CI42720813560) so the integration log stays current.


### T12.8 c3 complete; final naming metadata step

4.3-5056-c3 normal fetch/build/automated-native all PASS on source main
7d8a858eec01fabf37d10655c65d5311bbcba705 and Rootfd7c9a46bad4053af2e01811dab3cc136c6ebb9c.
Source post-main CI42723579364 and Root PR124 CI42724098688 pass. All31 arm64
maps/11required outputs,37 renders,1127 data identities,61 legal files/34credits,
SPDX1216files/13packages and9 source components pass. Installed/mounted unsigned
legal assets match; no excluded release stage was run. Native trace:
`4.3-5056-c3 g7d8a858eec01`. Proof:4.3-5056-c3-candidate-proof.json in the execution
workspace. Normal build log and native-candidate.json are under the configured
signing-output workspace for4.3-5056-c3. Historical notice hashes remain unchanged.

The final step retires the superseded read-only credential, renames the label,
integration branch and milestone, and selects celeste as packaging default so
its reviewed scheduled upstream workflow runs. The owner authorized autonomous
fork/branch naming work; main code/history stays untouched. CI now covers pushes
to the new integration branch too. Runtime product/UI identity centralization
continues in T12.1/.3/.4/.5/.7; [Cartes #112](https://github.com/pu-shd/celeste-archive/issues/115) remains open until its full identifier audit
is satisfied. [Cartes #56](https://github.com/pu-shd/celeste-archive/issues/112)'s eventual public-source/short-lived credential route remains
open despite this private-build read-only rotation. No actual app rebrand is
claimed by this metadata build.


### T12.8 final metadata and required HTTPS evidence ([Cartes #122](https://github.com/pu-shd/celeste-archive/issues/119))

The c3 normal VM build and all automated native checks passed on source
7d8a858eec01fabf37d10655c65d5311bbcba705; the full proof is
`work/catoastro-execution/4.3-5056-c3-candidate-proof.json`. Root PR126 passed
both jobs (42728173947) and merged as e1f0b1aff00fcca126d9f17f4d66e05100376835.
The packaging integration branch, label and milestone are now celeste,
celeste and Celeste 1.0. The packaging default branch is celeste so
the reviewed scheduled upstream-notice workflow can run; main was not pushed.
The original repository redirect remains intact. Only the old source deploy key
and CATOASTRO_SOURCE_SSH_KEY were retired after replacement CI acceptance; the
new source key remains read-only. [Cartes #56](https://github.com/pu-shd/celeste-archive/issues/112)'s long-term credential design stays open.
T12.8 remains open for runtime identifiers to be centralized with the product
rebrand; frozen notices, vectors and scientific format producer IDs are preserved.

Source PR42 passed all four jobs (42725155543) and merged as
55b7dee1fff9879c5f095d660814c77e6fc7ec43. The packaging post-merge input gate
42728971527 correctly rejected its stale main pin after this source advance;
this reviewed lock update restores the exact-main requirement. No gate is waived.
The HTTPS probe retains the original byte pin and adds two independent immutable
GNU/Python fixture pins. It requires at least one certificate-verified exact
payload and rejects any wrong bytes or certificate/hostname failure. Four
attempts use bounded 5/20/60-second backoff. Every endpoint's TLS status, HTTP
status, diagnostic header whitelist and first 512 body bytes enter the build log
and exported report. Real native loopback vectors cover all500, good+wrong bytes,
good+untrusted cert, outage+good, and good+wrong host. Fixture keys/certificates
remain inside the throwaway VM and outside exported evidence and shipped assets.

The promoted packaging helper passed all five actual native cases in a fresh
VM (`work/catoastro-execution/122-promoted-helper-evidence`). Packaging validates
every raw live/case report again after archive extraction and before candidate
acceptance, and adds required `network.https_pins` evidence to the native report.
Missing, malformed or incomplete evidence fails closed. Full c4 VM/native
acceptance and exact-head packaging CI are still required before closing [Cartes #122](https://github.com/pu-shd/celeste-archive/issues/119).


### [Cartes #122](https://github.com/pu-shd/celeste-archive/issues/119) full VM/native and artifact acceptance

4.3-5056-c4 normal fetch/build and all four automated candidate checks PASS on
fork55b7dee1fff9879c5f095d660814c77e6fc7ec43 and packaging
e5ba66a19a41e20750807012a5cfdb57b28f331e. The required network.https_pins check
contains all three live endpoints and all five real loopback TLS regression
cases. Both outage cases exercised the complete 5/20/60-second backoff; wrong
bytes, untrusted certificates and wrong hostnames were rejected. Temporary
fixture keys/certificates were generated only in the guest and never exported.
The explicit pause interrupted the first compile; stopped VM/process evidence
was checked, its abandoned build clone cleaned, and the prepared normal build
rerun. No failure was converted into a success or test skipped.

Build log: `/Users/bino/cartes-work/sign/4.3-5056-c4/arm64/logs/build.log`.
Native report: `/Users/bino/cartes-work/sign/4.3-5056-c4/arm64/reports/native-candidate.json`.
Proof: `work/catoastro-execution/4.3-5056-c4-candidate-proof.json`.
32 arm64 maps/11 required outputs,37 renders,1127 exact data identities,61 legal
files/34 credits, SPDX1216files/13packages and9 source components pass. The
installed tree and mounted local unsigned DMG have identical legal assets;
DMG SHA256:cd29b23043daa69bf0a9e06b6344ee8fcde35c236c72deadb5ff5508b2b2b872.
The186 pending data findings remain explicit and release_approved=false.
Source PR42 and packaging PR127 plus both post-merge workflows passed.

W12 follows the owner's single-identity approach. Source draft43 has one pure
branding unit and13 native identity vectors; Source draft44 has43 separate
product-only PO overlays,10 native overlay vectors and About/splash drafts.
All upstream PO files and u_translation.pas remain byte-identical, preserving
the exact source-license election without rehashing exceptions. Where existing
translation grants are pending, only the six product messages use English
fallbacks; unrelated translations and credits are retained. The actual native
overlay test caught and fixed an unrelated-translation reset. Widget branding
tests supplement the unchanged required Pascal Script credit program.
The explicit upstream allowlist has five files for this draft: Makefile.in,
install_darwin.sh, pu_main.pas, pu_about.pas and pu_splash.pas. All four frozen
T12.6 notice/CHANGES files and the upstream baseline are unchanged.
Full W12 candidate acceptance and [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) still remain; this is not the handoff.


### T12.3 merged-source pin; full c5 gate pending

Source PR43 (6f7d5789) and PR44 (96bf7483) passed all four required checks
(42729959406 and42741089162), then merged as a17990d2 and
6b25282d6aa2555e92813fa36698281a44fbe53e. The final main tree is identical to
the reviewed PR44 tree. The actual About/splash widget vectors passed in the
Linux ARM64 container alongside the unchanged required Pascal Script credit
program.314 source and476 packaging local checks pass without skips.
The normal c5 VM/native run must now prove the merged-source macOS widgets and
43 installed overlays. The accepted c4 snapshot and its reports are retained.
Product executable/bundle naming, data-directory migration, network identity,
versioning/icon drafts and [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) remain in progress; no final handoff yet.


### T12.2 icon review drafts

Three original GPL-3.0-or-later SVG drafts are in assets/icon-drafts: a blue
navigation compass, violet variable-star light curve, and teal catalog grid.
All have opaque1024px backgrounds extending to every edge, allowing the macOS26+
squircle mask to fill the canvas without transparent padding. There is no
upstream artwork, font, external image or wordmark.477 local checks pass with
zero skips. Native Quick Look rendered all three at512px; the rendered drafts
were visually inspected. These assets are not installed and do not replace
existing icons. Owner review and final icon export remain excluded from this
autonomous run; [Cartes #40](https://github.com/pu-shd/celeste-archive/issues/100) stays open for that review.


### T12.3 c5 accepted; T12.1 canonical application packaging

The complete normal 4.3-5056-c5 VM build and all four automated native checks
passed on fork6b25282d6aa2555e92813fa36698281a44fbe53e. The proof is
`work/catoastro-execution/4.3-5056-c5-candidate-proof.json`; build log and native
report are in the normal c5 output workspace. All35 arm64 maps/11 required
outputs,37 renders,1127 exact data identities,61 legal files/34 credits,
SPDX1259files/13packages and9 source components pass. All43 installed overlay
files match preferred source bytes. Actual macOS tests passed13 central identity,
10 overlay,15 About/splash and the unchanged13 Pascal Script credit vectors.
The unsigned local DMG SHA256 is
04d834f95c8851a894217e90f5a28fe3ab81b8d123f0cf9793f7333ce3ac3e75.
The186 pending data findings remain explicit; release_approved=false.

Source PR45 passed all four checks (42749093446) and merged as
cfe0d08a747c9d65a058a46bde432d75626d5da5. Product and companion names,
bundle/executable names, IDs, URLs and About strings remain owned by one
cu_branding.pas. Packaging reads its restricted literal/alias/concatenation
constants as data, never executes fetched code in the operator account, and
exports Catgen from the guest build. All three bundles use those exact names
and IDs. A generated PRODUCT-IDENTITY.json records the canonical unit hash and
constants before sealing; candidate tests require agreement with preferred
source and check every app plist and executable. Native paths and crash names
follow this identity; stable report check IDs and the frozen upstream baseline
retain their historical spelling. DMG layout/instructions use the same identity.

The footprint allowlist now explicitly reports11 upstream files; original PO,
u_translation.pas, T12.6 notices and CHANGES remain unchanged. Subsequent upstream
merges must preserve this central identity, overlay and checked footprint design.
Icon drafts merged in packaging PR130 with post-merge CI42750416997 passing;
assets/icon-drafts contains opaque, fullbleed SVG drafts for all three apps.
They await owner review and are not installed into the candidate. T12.1's full
c6 VM/native gate is next; data migration, network/versioning and [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) remain.


### T12.1 c6 full application bundle acceptance; next workstreams

Normal4.3-5056-c6 fetch/build and all4 automated native checks PASS on fork
cfe0d08a747c9d65a058a46bde432d75626d5da5 and packaging
48457c935a33cb76b664f6aabf10acf6d9b0f418. Source45 and packaging131 PR and
post-merge workflows pass. All three apps use central names, executables and
owner bundle IDs; the candidate identity matches canonical unit SHA256
71217d5b329955d802df3e8a66f2cdf053be1091b645688fab20baf6fb3875af. All11
Mach-O files are arm64 and linked only within the bundle or system. Native
launch, no-crash, real upstream database/no-INI and HTTPS evidence pass.
Actual20 identity,10 overlay,15 About/splash,13 unchanged Script-credit and
companion argv/space tests pass.37 maps/11 required outputs,37 renders,1127
exact data identities,61 legal files/34credits, SPDX1262files/13packages and
9 source components pass.43 installed overlays match preferred source bytes.

Build log: `/Users/bino/cartes-work/sign/4.3-5056-c6/arm64/logs/build.log`.
Native report: `/Users/bino/cartes-work/sign/4.3-5056-c6/arm64/reports/native-candidate.json`.
Proof: `work/catoastro-execution/4.3-5056-c6-candidate-proof.json`.
Source archive SHA256:dbbfe1a44d7fb2f574d2a094f140bc68d140e456d4f45cecf39cd681b55dd91c.
Local unsigned DMG SHA256:e36f0c23881bb261b71ff35d423a91cdccd7f8228be5817d83cb78cdf99c579b.
The186 pending data findings remain explicit and release_approved=false.

T12.5 draft source47 routes request/home/support/release/SAMP/help identity to
the branding unit. Four original form resources and the pinned HTML helper
remain unchanged; a separate adapter handles online help while retaining local
help. The first compile failure exposed a missing help-result type import; its
regression is in the required native widget program and the corrected head
requires all four CI checks before merge. Its allowlist explicitly contains17
upstream files; original PO, frozen UI vectors and T12.6/CHANGES stay unchanged.

T10.8 input-foundation draft source46 passes344 local checks and all4 CI jobs
(42754630334). It reproduces73 same-epoch Gaia G<=8 gaps from62723 Gaia/8404
BSC stars; unrestricted Gaia counterparts identify3 existing faint variables,
leaving70 candidate factual supplement rows. No new default is installed yet;
the selected-facts manifest, converter, NC-data retirement and optional
original-source user-consented download/conversion remain required. T12.4
profile import has recorded first-red tests and a separate native file-copy
implementation in progress. T12.7 artifact/version identity and draft review,
plus final inventory, remain; [Cartes #39](https://github.com/pu-shd/celeste-archive/issues/99) is not closed early. No final handoff yet.


Source47 corrected review ca15d54e5b79060e12d8ba0ebab9f4d97e834644 passed all4 checks and merged as e384a1caf22091911805e8b549e9d3f7e8ea8ab9. The native network widget program passed in the ARM64 Linux container. Packaging now pins the actual merged main; the normal c7 VM/native run must establish macOS acceptance. The existing c6 proof is retained.


T12.5 accepted: normal4.3-5056-c7 build and automated native checks PASS, Source47 e384a1caf22091911805e8b549e9d3f7e8ea8ab9, Root132 a32cb314d95a04f633fb8fb3f090b229d4cffa50. All PR and postmerge CI passed. The build passes13 actual network/help checks,17-file upstream footprint,20 identity checks,10 overlays and15 About checks. Full artifact proof is work/catoastro-execution/4.3-5056-c7-candidate-proof.json; unsigned local DMG only.

T12.4 Source48 reviewed b0ebed49093ddecbf453b7d5e19c1a3004744dbf passed all4 CI jobs and merged as 69e29ebe27a75d51408d3b1ab6627b90ce675128. The packaging native gate now requires the exact guest-built ARM64 profile driver. It exercises explicit decline then accept, verifies imported database and own user catalog byte-for-byte, launches the new app from its new profile, and requires the original SkyChart profile snapshot to remain unchanged throughout.27 native import vectors and532 local packaging checks pass. c8 normal VM/native acceptance follows; task remains open until that passes. Identity stays in cu_branding;17 upstream paths, unchanged original PO files and frozen modification notices.


T10.8 conversion milestone (still open): draft fork PR46 head6a88d35014ca12efd75146778af892673053e3f7 adds deterministic fixed-width Catgen projects and strict native record comparison.371 local source checks pass with0 skips. The accepted c7 ARM64 Catgen and actual gcatunit reader passed all62793 records in an isolated VM:62723 Gaia DR3 G<=8 epoch2016 and70 measured BSC5 missing-star facts epoch2000/V. The maximum decoded-vs-exact-encoded coordinate error is4.62e-13degree; original-position error1.394e-7degree, within the format's half-milliarcsecond bound; maximum magnitude error0.0005mag. New adjacent-integer regression rejects wrong coordinates. No existing gate/oracle/exception rehash. Evidence is tests/data/free-star-native-recorded.json in PR46 and local work/catoastro-execution/117-real-catalog-native-proof.json. Issue evidence: https://github.com/pu-shd/celeste-archive/issues/117#issuecomment-6824187539 . The default wiring, constellation compatibility, NC-data retirement/archive audit, old-catalog comparison and optional consent/download/convert/render flow remain open. This milestone does not approve release.


T12.4 clean-image correction: c8 normal build passed and27 native import vectors passed, but its initial native orchestration failed because the intentionally developer-tool-free clean image has only a Python/Xcode-install stub. The gate now uses macOS base utilities over a strict bounded NUL transport for complete kind/mode/SHA snapshots and explicit marker/database/catalog checks. The same original Python reference models remain tested against real owned fixture files; no preservation requirement was removed. A no-Python regression first failed, then passed;542 local packaging checks pass,0 skips. The corrected automated c8 probe passes real explicit decline and accept, exact database/catalog bytes and unchanged original snapshots, with new-profile trace4.3-5056-c8 g69e29ebe27a7. No runtime was installed in the clean image. The failed log is retained at work/catoastro-execution/T12.4-c8-supervisor.log and successful probe at T12.4-c8-native-clean-fix-probe.log. A fresh c9 complete build/native run must include this corrected packaging source before acceptance closes.


T12.7 implementation in review: fork PR49 head261732b5e2e2a2c30f236a3d2bbac496532eda6e defines1.0.0-rc.N (N=1..255), Apple short1.0.0/build1.0.0fcN and upstream4.3-5056 ONLY in cu_branding.pas. Main/About/network reference it; upstream cdcver4.3t is intentionally preserved for settings/catalog compatibility.326 source local checks pass,0 skips;6 extra native vectors are mandatory. The upstream footprint stays17 allowed paths; upstream PO/forms and frozen T12.6/CHANGES remain unchanged. Packaging adds strict source/requested/upstream equality, canonical bundle versions/artifact/source-prefix/SBOM/release metadata, and correct product routes for later owner manual/final testing. Release notes and DMG README drafts are docs/plans/celeste-release-notes-draft.md and docs/plans/celeste-dmg-readme-draft.md, awaiting owner review. The normal product-version VM/native gate remains pending after preceding c8 profile acceptance; no task is closed on these drafts.


T12.4 normal c9 acceptance passed: full fetch/build/native automated run after packaging PR134 merged as0739bb9067e2d43c41dd854b80f1c8dea1e3a2f0, fork69e29ebe27a75d51408d3b1ab6627b90ce675128. It preserves the clean-image no-runtime boundary and tests actual decline/accept/import/app launch with all original snapshots unchanged. c8 failed run and successful corrected probe remain recorded; c9 includes corrected corresponding packaging source.

T12.7 reviewed Source49 261732b5e2e2a2c30f236a3d2bbac496532eda6e passed all4 CI jobs and merged as 97552e9a353b77ea1e8b74d974138aeae55c4722. Packaging now pins this actual main commit. Canonical product version1.0.0-rc.1, upstream4.3-5056; normal full VM/native acceptance follows packaging CI. Owner review drafts remain pending.


T12.7 agent implementation accepted:1.0.0-rc.1 full normal fetch--provisional/build/native automated suite PASS, fork97552e9a353b77ea1e8b74d974138aeae55c4722 (Source49), packagingbb905056c630076165fc3772fa02cf90178fd8b8 (Root135). All PR checks, including release-validation/evidence, and postmerge CI passed.566 local packaging/326 source checks,0 skips. Canonical unit SHA711f2af8c89b8d941e0cf6d3dcae9a49480aab0c858f05e5192f8a16a0cf5407 supplies product1.0.0-rc.1, Apple short1.0.0/build1.0.0fc1, source4.3-5056 and all3 names/IDs. Product assets/source prefix are celeste. Required native programs pass20 identity,10 overlays,15 actual About,13 required Script-credit,13 actual network/help,27 import and6 product-version checks. Full artifact proof work/catoastro-execution/1.0.0-rc.1-candidate-proof.json passes source/SBOM/legal/41 link maps/11 required maps/11 ARM64 Mach-O/37 renders/1127 exact data files/43 overlays. Source archive SHAd246f6c8966177cf842cbb186747e4e1ee50a1b717adc277561632bb8b3d65c8; unsigned local DMG SHA13ac22341afd0bc3a42c630fcf5d68260932e58f95072a4c1f667c062dbcfb43. No forbidden stage ran. Draft release notes/DMG README now identify this exact tested build; owner review remains pending. Product/UI naming work is implemented; icon/About review remains owner-only.

T12.4 acceptance closed in [Cartes #42](https://github.com/pu-shd/celeste-archive/issues/102) (https://github.com/pu-shd/celeste-archive/issues/102#issuecomment-6824152235) against full c9 and its complete artifact proof. The c8 failure and corrected probe remain preserved.

T10.8 next-candidate work: draft Source46 headf1db27b4c009cc66125ddf7436084b5f713edaae follows accepted main and reserves1.0.0-rc.2 centrally.387 local source checks pass,0 skips. The actual converter/reader validates all62793 records, and the actual index/lookup program passes all820 existing constellation endpoints plus3 separate epoch,5 unknown-observation and6 invalid-metadata vectors. Gaia IDs use the public text-ID format19 to avoid truncated binary-ID search keys; no Catgen code or frozen F1–F5 oracle changed. A second full conversion using the independently compiled acceptedrc1 converter reproduces all104 catalog files byte-for-byte. Only identifier associations are exported from the research matching; no BSC observation beyond the70 approved gap facts. Original optional Hipparcos input is pinned from official CDS VizieR (53316318bytes, SHA58ceabb104d647160d9437ce6e513a02a036bb4ad9f8879a5a22fd52943616e0); metadata only is committed, actual NC data stays outside the repository/artifacts. Default activation/retirement, per-endpoint epochs, old-catalog comparison and full optional UI/consent/download/conversion/rendering remain open. Release approval stays false (current candidate186 pending datasets).


T10.8 build-time pipeline milestone: Source46 now pins the62723-row Gaia query,
exactly70 selected pre-Hipparcos BSC facts,2853 HR associations, and the107-file
output recipe (104 catalogs plus3 verbatim metadata copies). No generated binary
catalog output is committed. Fresh macOS VM proof
`work/catoastro-execution/117-default-pipeline-native-proof.json` passes every
record, all2853 native lookups,820 required endpoints, separate epochs/unknown
values/malformed-map vectors, and all107 exact sizes/hashes before installation.
Two earlier prototype failures are retained: the prototype copied a nonexistent
companion Frameworks directory, then the new verifier used Python3.10's zip
keyword on the build VM's Python3.9.6. The deployment regression precedes the
compatibility fix; the same numeric and hash gates now pass on the actual VM.
These are intermediate proofs; default activation, data retirement, native app
rendering and optional Hipparcos consent/download/conversion remain open.

Owner rebrand maintenance rule: canonical identity remains in cu_branding.pas;
original PO files stay unchanged, with43 product-name overlays. FrozenT12.6
notices and CHANGES.md stay byte-identical. The rebrand footprint remains17
reviewed upstream paths, measured against upstream/4.3-5056 and the immutable
prebrand inventory. Subsequent [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) scientific-data/application edits must be
reported separately with an explicit per-file issue/reason/evidence and exact
before/after identities; they do not become blanket rebrand exceptions.
The footprint tests reject later unreviewed edits, stale entries, changed
translations, resurrection of retired source and altered frozen notices.


T12.1/#39 and T12.3/#41 closed against the accepted full1.0.0-rc.1 build and
actual identity/About/translation widgets; owner visual review remains pending.
Evidence comments6763275488 and6763276322 retain the exact source/build/CI links.

T10.8 Part A merged: SourcePR46 review87c1b189477e4fbb68285c12a69d15830c2dff29
passed all4 fork CI jobs in42790631525 and merged as
ddc3f0bd16f9c16e058645e793417318e342e4bb.451 local source checks pass,0 skips.
The actual Linux ARM64 application driver passes4 configuration vectors, both
complete retained constellation loaders (1395 segments,2790 endpoints,232 with
mixed source epochs) and named-HR lookup. The build generates107 exact files
from62723 pinned Gaia rows,70 selected bright-star facts and2853 aliases.
All60 recorded observational/research payloads are retired from the snapshot.
The installation manifest now covers1181 files with133 known pending unrelated
rights findings; no existing gate or pending identity is relaxed.

Packaging pins the actual merged source.600 local checks pass,0 skips; the VM
build now exports a mandatory SHA-bound catalog proof and validates the complete
application-vector output. Automated native reports require catalog.free_default
and a controlled actual-app stars-on/off pixel comparison. Both exported chart
settings must differ only in ShowStars, use the owned default/supplement, and
have no unrelated star catalogs active. Blank/identical/legend-only/unparsed
images fail. The prototype's first opaque-horizon fixture produced identical
images; the corrected equatorial fixture produced37358 changed pixels,34889
outside the legend. This prototype used acceptedrc1 to establish the test method;
normal1.0.0-rc.2 VM/native acceptance follows packaging CI and remains pending.

The optional original Hipparcos flow and fixed old-catalog sample comparison
remain open in [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117). New worktree ws/T10.8-optional-hip begins from the accepted
Part A source branch; it has no implementation yet. No final handoff is claimed.


T10.8 Part A normal acceptance passed:1.0.0-rc.2 full tooling fetch--provisional,
VM build and automated native suite all PASS. Forkddc3f0bd16f9c16e058645e793417318e342e4bb,
packagingPR138 actualmainf94843e1abf02bda54f1c25a1a8ea84072891146. Fork review/main
CI42790631525/42792793869 and packaging review/main42792908542/42793336442 all PASS.
600 packaging and451 source local checks,0 skips. Build log:
`/Users/bino/cartes-work/sign/1.0.0-rc.2/arm64/logs/build.log`;
native report `.../reports/native-candidate.json`. Full artifact proof:
`work/catoastro-execution/1.0.0-rc.2-candidate-proof.json`.

The new catalog.free_default and render.free_default_stars automated checks pass:
62793 native records,107 exact outputs,2853 aliases,820 required endpoints,
1395 segments/2790 endpoints/232 mixed-epoch segments. Actual Gaia-only primary
plus owned bright supplement render has31797 changed pixels,29212 outside the
legend; saved chart settings differ only in ShowStars. All unrelated star catalogs
are off. Identity/About/network/import/version checks,37 native texture renders,
41 link maps/11 required maps/11 ARM64 Mach-O files and43 overlays also pass.
1181 installed data files match exactly,133 unrelated pending findings remain.
No retired NC star payload remains in the candidate or corresponding source;
the source scan also rejects duplicates by recorded size/hash and any original
optional53MB input. Source contains pinned free inputs and generation recipe,
with no committed generated star catalogs. Canonical identity SHA:
b4cd768642bb8813a4def9f47142e511bcd96b46209280447c82434ac41b1c6e.
Source archive SHA0eb14f6a21d6468abd01c80b0b1726ceed88b9d4d375540778c4252d7ff9d1ef;
unsigned LOCAL DMG SHA950f63345c18e8496bd84a6e3f926e0e212a6c5964b59911fce6222a080b6bc0.
No signing/notarization/verification/publishing or release creation ran.

T10.8 Part B continues in draftSourcePR50, ws/T10.8-optional-hip. The original
public-format parser passes33 actual macOS vectors; core private installation
now passes18 actual macOS checks with the bundled converter and owned synthetic
records, including six-digit HIP IDs, measured-zero/negative values, decline,
prior terms SHA, exact private manifest and re-use/collision checks. A first
native install rejected the wrong in-memory header structure; it now reads the
actual on-disk header and validates staging before atomic installation. Native
production-original download/consent widgets/conditional credits/rendering and
fixed old-catalog sample comparison remain open. [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) is not closed; no final
handoff is claimed. The same17 rebrand paths and frozen legal/scientific evidence
remain unchanged, with explicit scientific-feature identities tracked separately.


T10.8 Part B latest milestone (supersedes the18-check interim paragraph):
Source draftPR50 now includes33 native parser checks,24 private-install checks,
18 actual consent widget checks and7 private-primary free-HR fallback checks.
All452 source local checks pass with zero skips. Native original-source network
probe117-optional-original-native-2 passed with production download UI and pins:
117955 converted/native-read observations,4196 negative parallaxes,67 measured
zero-motion cases; maximum position error0.000000138889 degree, V error0,
motion error0.000000234070 arcsec/year, parallax error0.000000027542 arcsec.
Decline left nothing installed; exact terms preceded download and local manifests
retained source/date/checksums. Native probe4 also passed with the actual visible
About Authors tab, full installed ESA credit, original authors and Script credit.
Probe6 rendered the optional primary alone:37375 changed pixels,34889 outside
the legend, no supplements or unrelated star catalogs active. Retained private
configuration proves the primary path; chart files omit that global path, so
both native artifacts are required. Saved chart settings differ only in ShowStars.
All original NC source and converted rows stayed in throwaway VMs; exported
proof contains aggregate errors and rendered test images only, never payloads.

The fixed24-star comparison against accepted1.0.0-rc.1 now passes:12 Gaia and
12 BSC aliases, exact new identifiers, common epoch2000; maximum separation
0.839106215 arcsec, V/V difference0.05, absolute G/V difference0.599. Fixed sample
and bounds preceded observation in tests/data/free-star-old-sample.{json,md}.
BSC rounding/epochs explain positional differences; G/V are different bands,
with no claim of V photometric equivalence. Log117-old-star-sample-native-1-vectors.log
contains only identifier pass statuses and aggregate maxima, no old source rows.

The candidate version is reserved centrally as1.0.0-rc.3. Draft SourcePR50 head
b094ae9a9fb0232093e6d0e3fe46e28379cbd9b6 is undergoing all4 required CI jobs
(42804266847). Earlier5155e10c compliance/dependency jobs passed; its remaining
jobs were superseded by the new exact head, not accepted as completed gates.
Rebrand footprint stays17, original PO overlays43 and frozenT12.6/science files
unchanged; separate scientific-feature footprint is71 exact upstream paths.
Packaging now requires a SHA-bound ARM64 optional acceptance driver and a
mandatory catalog.optional_original native check (actual consent, original
network download, private conversion, all-record comparison, visible credits,
optional-only pixel rendering). Existing free-default gates remain unchanged.
621 packaging local checks pass with zero skips. Normalrc3 full build/native and
artifact/source proof are still required before closing#117 or final handoff.


T10.8 final implementation accepted by fork CI: SourcePR50 review7ed372887a06c2f922b9584c5bdc62e27f38ff77
passed all4 exact-head jobs in42807516829 and merged ase8ccb4d75306a64c1b4d4e0f74cda38395a41b0c.
The actual merged tree equals the reviewed tree.453 source local checks pass,
zero skips. Quoted original-source legal terms now load from pinned readable
metadata; scanner scope/rules/exceptions are unchanged. Installer29, terms19,
actual settings8 and HR fallback7 native checks pass. Integrated native probe7
repeats all117955 original observations, visible About credit, and optional-only
rendering. Scientific-feature footprint72; rebrand17 and43 overlays unchanged.
Packaging imported reports also require the automated optional check;627 local
checks pass, zero skips. Normal1.0.0-rc.3 VM/native/artifact acceptance follows.


PackagingPR140 passed both exact-head checks and merged as
27fe159b6fa7b6215de98867a3f614a92ba58fef. Normalrc3 fetch then failed before
compilation because the sanitized Git environment omitted SSH_AUTH_SOCK and
could not authenticate to the private fork. A recorded failing regression now
allows only the source-agent socket, with fixed agent-only SSH on macOS (SSH
configuration, private identity files, Keychain and forwarding disabled).
Linux CI without an agent retains its existing configured read-only source key;
this does not change [Cartes #56](https://github.com/pu-shd/celeste-archive/issues/112) credential governance. No other operator environment
values or arbitrary SSH-command override are forwarded.630 local checks pass,
zero skips, and a real private-source ref query returns exactly e8ccb4d75306.
Normalrc3 fetch/build/native will resume after the focused packaging fix passes
CI; no candidate was produced or overwritten by the failed fetch.


T12.8 final identity audit found one active legacy scientific-downloader HTTP
user agent. SourcePR51 reads ProductName/ProductVersion from cu_branding.pas,
with strict missing/ambiguous/unsafe identity failures and real Request-header
regression checks. Original scientific producer/algorithm tags and bytes remain
unchanged. This adds no upstream path: rebrand17/scientific72/PO43 stay fixed.
461 source local checks pass, zero skips. SourcePR51 review08d52151a5e29908dd2e03a1564d75dc6d7a6d78 passed
all4 exact-head CI jobs and merged ase543c7973f5c13b1c505fa0eea3aa19765c05b30.
Version1.0.0-rc.4 is reserved centrally; normal VM/native/artifact acceptance will
use that exact final fork main. The separate normalrc3 run continues as evidence
for the optional catalog integration and is not the final handoff candidate.


The complete normalrc3 build/native/artifact proof passes all7 automated checks,
46ARM64 maps/11required outputs,37textures,1181exact data files,1318SPDX files
and9source components. [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) is closed on that evidence;133other rights findings
remain explicit and [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) stays blocked. The finalrc4 build failed closed after
all15About assertions because Cocoa processed a queued scroller callback after
the short-lived fixture had freed its controls. SourcePR52 corrects event-loop
lifecycle in both About fixtures, preserving every15branding/13credit check and
the zero-exit gate.40actual native processes pass with Always/Automatic
scrollbar preference arguments. No production/widgetset, license policy, frozen
notice, oracle or upstream footprint changed. Versionrc5 is reserved centrally.
SourcePR52 review5b6ad99097e0eccc94613cd18cfd553d12b718fb passed all4exact-head CI jobs and merged as2f7d16f217d653b24bca39c63bf5a2dac0e1a94b.
461local source checks pass, zero skips; normal1.0.0-rc.5 VM/native/artifact proof
follows this accepted final pin.


## Final accepted candidate — ready for manual testing

**Celeste 1.0.0-rc.5** passes the normal fetch, complete throwaway ARM64 macOS
VM build and all seven automated native checks. Source main is
`2f7d16f217d653b24bca39c63bf5a2dac0e1a94b`; packaging build snapshot is
`dd1a02d6a816b937a5d075d84d2eeb3408fa3d53`. Source PR52 and packaging PR143
passed all exact-head jobs before merge. Both actual-main workflows also pass:
[fork, four jobs](https://github.com/pu-shd/celeste-archive/actions/runs/42828980941),
[packaging, two jobs](https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42829563185).
461 source and630 packaging local checks pass, with zero skips.

All seven native checks pass: launch, no crash report, explicit upstream-profile
import, free-default rendering, optional original-source catalog, free-default
records/HR references and pinned HTTPS. The optional flow exercises actual
consent/decline, real network download and private conversion, all117955 usable
observations and visible About credit; original data stays in the VM. [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) is
closed on the complete rc.3 proof and the final rc.5 repeats that acceptance.

Independent final artifact proof passes:46 maps/11 required ARM64 outputs, no
forbidden objects/files,37 renderer probes,1181 exact installed data files,
107 free-default files/62793 records,43 separate PO overlays,1318 SPDX files/13
packages and9 complete source components. No60 retired star payloads, duplicate
hashes or original optional NC observational input appear in candidate, source
or local unsigned DMG. Canonical branding and the Python HTTP identity consumer
are included byte-exact in corresponding source. The rebrand footprint remains
17 upstream files;72 separate scientific-feature identities remain explicit;
T12.6 notices/CHANGES, upstream PO files and scientific oracles are unchanged.

Actual final-main license scans report3647 REUSE files/501 exceptions and1071
ScanCode files/62 exceptions (316 raw findings/254 documented interpretations),
zero errors.1181 installed data files have133 other pending rights records.
The former default-star finding is resolved; [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) remains blocked for the other
rights reviews. None of these counts is blanket release approval.

Final evidence paths:

- VM log: `/Users/bino/cartes-work/sign/1.0.0-rc.5/arm64/logs/build.log`.
- Native report: `/Users/bino/cartes-work/sign/1.0.0-rc.5/arm64/reports/native-candidate.json`.
- Link-map report: `/Users/bino/cartes-work/sign/1.0.0-rc.5/arm64/reports/linkmaps.json`.
- Ignored complete proof: `work/catoastro-execution/1.0.0-rc.5-candidate-proof.json`.
- Ignored actual-main license summary: `work/catoastro-execution/1.0.0-rc.5-source-license-scan-summary.json`.

Source archive SHA256: `b59ead715cd95aae424a5b9505683ff8412fbd1801759c5ff0e10cd466ba3fe6`.
Local unsigned DMG SHA256: `739bbfe78762da380e0ff160cfd9fac5e902a534b2cbf9a7e1e94357ebe1d16d`.

[The final handoff](celeste-handoff.md) includes exact owner manual-test and
subsequent sign/notarize/verify commands, all draft links and remaining blockers.
[Cartes #40](https://github.com/pu-shd/celeste-archive/issues/100) icons and#45 release notes/README await owner review; [Cartes #47](https://github.com/pu-shd/celeste-archive/issues/107) release attachment,
[Cartes #56](https://github.com/pu-shd/celeste-archive/issues/112) credential governance, [Cartes #114](https://github.com/pu-shd/celeste-archive/issues/116) manual symptom retest and#50 owner release stages
remain explicit. [Cartes #120](https://github.com/pu-shd/celeste-archive/issues/118)/W15 is queued after this handoff and was not started. No
signing, notarization, verification, publishing, release or third-party contact
occurred. All authorized work is done or recorded as blocked/owner-only.


## T12.2 approved production icons — accepted

The owner's three exact approved SVGs now ship as the main, VarObs and CatGen
icons in provisional Celeste 1.0.0-rc.6. Source PR54/55 are merged; source
PR/main CI passes all four jobs. Packaging PR147 includes 705 passing local
tests, zero skips. The rebrand footprint stays 17; original notices and data
remain unchanged. [Cartes #45](https://github.com/pu-shd/celeste-archive/issues/105) is already closed on owner approval.

After a fresh VM confirmed restored outbound HTTPS on 2026-11-11, the normal
full rc.6 build passed, including 4477 OpenSSL tests, four mandatory Cocoa icon
restoration checks, all three live verified HTTPS inputs and all five negative
HTTPS regressions. All seven automated native checks pass. Independent proof
validates 47 ARM64 maps, 1325 SPDX files, nine owned artwork/provenance files,
1181 exact data-file hashes, nine upstream source components and the complete
hash-identical packaging source snapshot. Preferred SVG bytes are unchanged.

The prior network-failure evidence and original rc.5 candidate are preserved.
The [accepted T12.2 handoff](t12.2-icons-handoff.md) records hashes, CI, current
candidate paths and owner manual-test steps. Manual testing and the other
rights/credential/release tasks remain separate; no release stages ran.


## Private repository consolidation — 2026-11-11

The owner requested consolidation before retiring the source deploy key. Both
histories now live in private `pu-shd/celeste`, source on `main`, packaging
on `packaging`, with original layouts and commit IDs intact. All 78 recorded
Cartes branch histories are retained; Cartes stays historical for evidence URLs.

Source PR56 and packaging PR57 passed their exact-head and merged-branch gates.
The normal isolated rc.6 VM build, all seven automated native checks and full
artifact/source/SBOM proof pass; the migrated detector passes with no new tag.
The old source deploy key and Cartes secret were then deleted. The
[consolidation handoff](repository-consolidation-handoff.md) contains the final
post-retirement CI and cutover receipts, plus current owner steps.

[Cartes #114](https://github.com/pu-shd/celeste-archive/issues/116) is closed on the owner accepting the automated equivalent; [Cartes #40](https://github.com/pu-shd/celeste-archive/issues/100) and [Cartes #45](https://github.com/pu-shd/celeste-archive/issues/105) are
closed. [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) rights review, [Cartes #47](https://github.com/pu-shd/celeste-archive/issues/107) release attachment and [Cartes #50](https://github.com/pu-shd/celeste-archive/issues/110) owner release stages
remain open. Earlier progress entries preserve their original state and evidence.

## [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) existing evidence and installed-data review — 2026-11-11

Source PR59 establishes original grants through exact source identities and
complete retained terms. REUSE exceptions fall from 501 to 469, ScanCode
exceptions from 62 to 20, and pending installed-data records from 133 to 109.
Counts overlap. The per-path ledger covers every resolved and remaining entry;
all 1181 installed-data identities remain unchanged. Source suite: 495 tests.

Packaging PR60 pins source f7f41543fa96ce95d0ac373141f5afc4d804072a. Its 718-test
suite checks that actual release clearance still rejects the two open reviews.
The normal full ARM64 VM build, all seven automated native checks and full
source/SBOM/icon/data proof pass. Native retries exposed and fixed evidence-log
reuse and incomplete profile settings; parsers, comparisons and timeouts remain
strict. The build snapshot and later test-harness revision are recorded separately.

The [rights-review handoff](rights-review-handoff.md) records evidence hashes,
CI links, unresolved groups and owner steps. [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) remains open. No release
stage, replacement/removal decision or third-party contact occurred. [Cartes #47](https://github.com/pu-shd/celeste-archive/issues/107) still
needs a release attachment; [Cartes #50](https://github.com/pu-shd/celeste-archive/issues/110) remains owner release work.

## Cartes tracking and evidence retirement — 2026-11-12

The owner authorized moving the remaining Cartes records to Celeste and
deleting the old repository. All 58 issues transfer with their original state;
89 PRs become closed archival issues. The permanent private snapshot preserves
245 runs, 247 execution logs, 23 original-digest artifact ZIPs and full original
discussion/review metadata. All 78 branch tips and 288 evidence commits remain
reachable in Celeste. No release or initialized wiki was present.

The [retirement handoff](cartes-retirement-handoff.md) and central index record
the actual new tracking IDs, restoration procedure, source/packaging validation
and deletion gate. Rights review is now Celeste #109; SBOM attachment #107;
owner release steps #110. All seven original open tasks remain open. Original
hash-pinned grants, clean-room records and candidate artifacts stay unchanged.
The final API deletion and CI receipts are published on archive issue #61.
No secret, token, key, permission or release stage is introduced by retirement.
