# catoastro handoff — 2026-11-09

Provisional **4.3-5054-c74** passes the repository's full VM build and automated
native test. It is available for owner manual testing. The complete plan is
**not release-cleared**: T13.4 remains blocked, and the owner explicitly queued
catalogue remediation ([Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117)) and W12 after this handoff. This run stops here
with those limits recorded.

## Exact candidate and evidence

| Item | Value |
| --- | --- |
| Fork main commit | `2f412ffb4cf675cf170b5512eaf0229912e30fd1` |
| Packaging build snapshot | `2ae05a13818dbdfe503a3629d1b34a9927482776` |
| Displayed trace revision | `4.3-5054-c74 g2f412ffb4cf6` |
| Build VM | `cartes-build-4.3-5054-c74-c4d5c9f7` (throwaway clone, cleaned) |
| Golden / clean images | `cartes-golden-871eb2ec224989d3` / `cartes-clean-d9308370a145212e` |
| Toolchain | arm64; FPC 3.2.3; Lazarus `62c14a4d18c81f222127d42ce9b89b922c63fcbf`; macOS/SDK 27.2; deployment target 11 |
| Candidate | `/Users/bino/cartes-work/sign/4.3-5054-c74/arm64/candidate/Cartes du Ciel` |
| VM build log | `/Users/bino/cartes-work/sign/4.3-5054-c74/arm64/logs/build.log` |
| Automated native report | `/Users/bino/cartes-work/sign/4.3-5054-c74/arm64/reports/native-candidate.json` |
| Link-map report | `/Users/bino/cartes-work/sign/4.3-5054-c74/arm64/reports/linkmaps.json` |
| Legal-assets report | `/Users/bino/cartes-work/sign/4.3-5054-c74/arm64/reports/legal-assets.json` |
| Full independent artifact proof | `work/catoastro-execution/4.3-5054-c74-candidate-proof.json` (local, ignored) |

The normal commands completed with exit0:

```zsh
./scripts/fetch.sh --version 4.3-5054-c74 --provisional
./scripts/build.sh --version 4.3-5054-c74
./scripts/test.sh --native --version 4.3-5054-c74 --automated-only
```

All seven guest boundary checks pass. No host profile was read. Automated checks:

```text
launch.skychart: pass — running after 20s
no_crash_report: pass — none
launch.with_existing_upstream_profile: pass — real c2 database, no INI,
  running after 20s; trace revision 4.3-5054-c74 g2f412ffb4cf6
```

The upstream profile is created only inside a clean VM using the retained,
byte-pinned c2 candidate. Keep that candidate and its manifest under
`/Users/bino/cartes-work/sign/4.3-5054-c2/arm64/`; the native check fails if it is
missing or changed. Manual questions were not run; the `tested` stage remains
incomplete by design.

## Gate output and prepared assets

```text
link maps: PASS
maps: 31; required outputs: 11; architectures: [arm64]
forbidden objects/units:[]; forbidden files:[]; parse/errors:[]
renderer previews: 37 PASS
installed data: 1127 exact paths/hashes/sizes; no extras/missing/changed
legal files: 61 plus NOTICES.txt and CHANGES.md ; 34 exact texture credits PASS
SPDX 2.3: 1216 files / 13 packages; official schema, references and file hashes PASS
corresponding source: 9 full components; all 8 required groups and 54 required files PASS
```

The source archive also contains the exact new startup-trace unit. Original
compiler/library sources, native tarballs, preferred font sources, regeneration
pipelines and their pinned inputs are retained. The installed legal inventory
includes the actual BGRABitmap 11.6.6 modified-LGPL grant and libavif credit.

Prepared assets are under
`/Users/bino/cartes-work/sign/4.3-5054-c74/arm64/prepared/`:

- `cartes-du-ciel-4.3-5054-c74-unsigned-legal.dmg`: local unsigned DMG, mounted
  read-only and checked against all legal/credit bytes and the GPL3 README.
  SHA256 `30558f24449b97bb6120c5ee3e8cf1aa59305a36b8d7a27ea895c11e0e160235`.
- `cartes-du-ciel-4.3-5054-c74-source.tar.gz`:
  SHA256 `423272c247c047752510119588902217a9c61df07fd473b45c44f22ac02ce638`.
- `cartes-du-ciel-4.3-5054-c74-macos-arm64-sbom.spdx.json`.
- Full notices and the separate legal-text archive are prepared alongside them.

The candidate SBOM describes these unsigned bytes. The implemented final asset
path regenerates it from the owner's signed/stapled tree. No release or upload
was created.

## License scan summary and blockers

Actual fork-main artifacts from
[workflow42677918988](https://github.com/pu-shd/catoastro/actions/runs/42677918988):

| Scan | Files | Remaining findings | Errors | Release approved |
| --- | ---: | --- | ---: | --- |
| REUSE |3551|561 recorded exceptions|0|false|
| ScanCode |1060|62 exceptions;316 raw findings,254 documented interpretations|0|false|
| Installed-data provenance |1127|186 pending rights records|0|false|

T13.4/#49 remains blocked. Two `license_review` items are open: application/
libraries and base data. Three native/FPC/LCL groups are approved; nonfree
quicksat is excluded. Scanner success with recorded exceptions is not blanket
rights approval. See [catalogue review](../provenance/catalog-license-review.md)
and [license review](../licenses.md).

ESA's primary catalogue terms and the XHIP recipe leave unrestricted
redistribution of the incorporated Hipparcos/Tycho material unestablished.
Current candidate/source assets retain that unapproved catalogue. The owner's
[Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) decision queues a free Gaia default plus an optional, user-accepted
original-source Hipparcos download **after this handoff**. No T10.8 work started.
The publish gate stays closed.

## Tasks completed and owner work left

Phase 0 and required Phase 1 task scopes are complete. This includes the separate
clean-room specification/review/implementation work, native/data replacements,
source-built toolchain/dependencies, and T8.4's authorized replacements.
T3.2/T7.2/T8.2 were skipped by owner decision. T12.6 modification notices and
CHANGES.md are complete within W13. T13.1 and T13.3, the T10.3 policy follow-up
[Cartes #105](https://github.com/pu-shd/celeste-archive/issues/114), and the T13.2 implementation have final c74 artifact evidence.

Remaining items:

- **Blocked:** T13.4/#49, for the open source/data rights findings above. Catalogue
  remediation is explicitly assigned to post-handoff [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117).
- **Owner publication:** [Cartes #47](https://github.com/pu-shd/celeste-archive/issues/107) stays open because its acceptance includes a release
  attachment. SBOM generation/validation and future attachment code are complete.
- **Manual retest:** [Cartes #114](https://github.com/pu-shd/celeste-archive/issues/116) stays open. Both c71 reproductions and c74's required
  existing-profile probe survive20s. Startup-phase/exit diagnostics and the
  formerly blank revision are addressed; the original owner exit has not been
  reproduced or proven fixed.
- **Deferred W12:** T12.1–T12.5, T12.7 and T12.8. Future name: **Celeste**;
  current SkyChart/Cartes du Ciel product names and catoastro identifiers remain.
  O2 name clearance and O9 packaging-repository naming remain owner decisions.
- **Owner stages:** candidate manual questions, signing, notarization, final
  verification and publishing. [Cartes #50](https://github.com/pu-shd/celeste-archive/issues/110) remains open for that full release run.
- **Before public release:** replace the private-source CI deploy key ([Cartes #56](https://github.com/pu-shd/celeste-archive/issues/112)) and
  address the upstream4.3-5056/fork-merge workflow ([Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113)).

The retained arm64 Pascal Script runtime cannot call native functions; passing
CheckLst compiler/direct-binding fixtures does not establish script execution.
The existing Cocoa Header/ItemEnabled handle behavior remains recorded. The full
offline wiki manual is absent from source inputs; the upstream copy helper has
the same missing-input warnings as c71. Release notes, Varobs help and available
reference HTML are installed.

## Drafts awaiting owner review

- [Release notes](catoastro-release-notes.md).
- [Upstream message](catoastro-upstream-message.md), **unsent**. It offers the
  original gradient/Appdir fixes and future changes, and asks specific historical
  source/terms questions. No third party was contacted.
- [T1.1 IPro memo](../provenance/turbopower-ipro.md). The MPL argument is not relied
  upon; IPro was replaced.
- [T8.1 or-later memo](../provenance/indi-or-later.md), under the owner's bounded O4
  interpretation.
- Icons and About drafts remain deferred with W12/#40/#41. The retained Pascal
  Script credit is already present in the current About box.

## Exact next commands for the owner

From the same Mac, with the retained c2 baseline and existing output/state roots:

```zsh
cd /Users/bino/Downloads/cartes
git switch catoastro
git pull --ff-only origin catoastro
V=4.3-5054-c74
./scripts/test.sh --native --version "$V"
```

Answer the questions in the VM window. After manual acceptance and the owner's
signing/notary configuration, the requested owner-only stage commands are:

```zsh
./scripts/sign.sh --version "$V"
./scripts/notarize.sh --version "$V"
./scripts/verify.sh --version "$V"
```

These stages were not run. This provisional build cannot be published; public
release still needs the rights blockers and deferred release work resolved.

## Validation and retained failed attempts

- Source PR39 and main: [42676035011](https://github.com/pu-shd/catoastro/actions/runs/42676035011),
  [42677918988](https://github.com/pu-shd/catoastro/actions/runs/42677918988), all four jobs green.
- Packaging implementation: PR107/108/110/113/115/116 merged with green CI;
  [final code CI42680602914](https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42680602914).
  Local suite: 439 passed, zero skips; lint/type/schema checks pass.
- OpenSSL native suite: 347 test files/ 4477 tests, result PASS. Full c74 log also
  records startup normal/Halt17 vectors, nine HTTPS checks, unchanged original
  numeric/adapter fixtures and all native/data/render gates.
- c72 preparation was interrupted before compilation to correct the discarded
  SSH-stdin revision writer. c73 failed closed on three HTTP 500 responses at the
  unchanged HTTPS endpoint. Two isolated native runs then passed the same nine
  checks and hash. Its failure log remains under the c73 output root.
- c74 preparation retried after an Autoconf TLS timeout and a host SSH auth
  failure. Exact hash-verified cache reuse and agent-only host fetch recovered
  them; source/lock/expected hashes/retry bounds/gates did not change.
- Local orchestration/proof logs: `work/catoastro-execution/`, especially
  `T14-c74-resume-2-driver.log`, `c74-artifact-proof-driver.log` and
  `final-source-license-scan-summary.json`. Build output remains outside Git.
