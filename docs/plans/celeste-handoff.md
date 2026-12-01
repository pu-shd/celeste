# Celeste handoff — 2026-11-10

Current tracking and historical evidence now live in Celeste. See the
[Cartes retirement handoff](cartes-retirement-handoff.md) for migrated issue
numbers, preserved PR/run evidence and the final deletion receipt.

Latest rights evidence and provisional rc.6 candidate:
[rights-review handoff](rights-review-handoff.md). Source PR59 resolves 24
installed-data records and 42 ScanCode findings; 109 data records remain pending.
The full VM build, seven automated native checks and artifact proof pass. [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109)
and both clearance reviews remain open. Earlier candidate evidence stays historical.

Current repository and credential status:
[repository consolidation handoff](repository-consolidation-handoff.md).
Application source is on private `pu-shd/celeste` `main`; packaging is on
its `packaging` branch. The older candidate evidence below stays historical.

Subsequent maintenance run: [W15 upstream-tracking handoff](w15-handoff.md).
The candidate evidence below remains the original pre-W15 manual-test handoff.

Latest accepted candidate: [Celeste 1.0.0-rc.6 / #40 handoff](t12.2-icons-handoff.md).
The approved production icons, normal full VM build, all seven automated native
checks and final artifact proof pass. The historical rc.5 candidate below remains preserved.

Provisional **1.0.0-rc.5** is ready for owner manual testing. The repository's
normal fetch, complete throwaway macOS VM build and automated native test pass.
The Gaia default and optional original-source catalog are complete. Other
source/data rights findings remain blocked in [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109); this is not release approval.
All authorized work is complete or recorded below, and this run stops here.

## Exact candidate and evidence

| Item | Value |
| --- | --- |
| Fork main | `2f7d16f217d653b24bca39c63bf5a2dac0e1a94b` |
| Packaging build snapshot | `dd1a02d6a816b937a5d075d84d2eeb3408fa3d53` |
| Displayed trace revision | `1.0.0-rc.5 g2f7d16f217d6` |
| Product / Apple build / upstream | `1.0.0-rc.5` / `1.0.0fc5` / `4.3-5056` |
| Architecture / toolchain | arm64 only; FPC3.2.3; pinned Lazarus `62c14a4d18c81f222127d42ce9b89b922c63fcbf`; deployment target 11 |
| Golden / clean images | `cartes-golden-871eb2ec224989d3` / `cartes-clean-d9308370a145212e` |
| Candidate | `/Users/bino/cartes-work/sign/1.0.0-rc.5/arm64/candidate/Celeste` |
| VM build log | `/Users/bino/cartes-work/sign/1.0.0-rc.5/arm64/logs/build.log` |
| Automated native report | `/Users/bino/cartes-work/sign/1.0.0-rc.5/arm64/reports/native-candidate.json` |
| Link-map report | `/Users/bino/cartes-work/sign/1.0.0-rc.5/arm64/reports/linkmaps.json` |
| Optional download/conversion/render proof | `/Users/bino/cartes-work/sign/1.0.0-rc.5/arm64/reports/optional-star-catalog/report.json` |
| Complete artifact proof | `work/catoastro-execution/1.0.0-rc.5-candidate-proof.json` (local, ignored) |
| Source-main scan summary | `work/catoastro-execution/1.0.0-rc.5-source-license-scan-summary.json` (local, ignored) |

Normal commands completed with exit 0:

```zsh
./scripts/fetch.sh --version 1.0.0-rc.5 --provisional
./scripts/build.sh --version 1.0.0-rc.5
./scripts/test.sh --native --version 1.0.0-rc.5 --automated-only
```

All required guest boundary checks pass; no host profile was read. Automated checks:

```text
launch.skychart: pass
no_crash_report: pass
launch.with_existing_upstream_profile: pass
render.free_default_stars: pass
catalog.optional_original: pass
catalog.free_default: pass
network.https_pins: pass
```

The profile check creates a real upstream database inside a clean VM using the
byte-pinned 4.3-5054-c2 baseline, removes its INI and tests explicit profile import.
Keep that candidate and its manifest under `/Users/bino/cartes-work/sign/4.3-5054-c2/arm64/`.
Manual questions were not run; the `tested` stage remains incomplete by design.

## Gate output and prepared assets

```text
link maps: PASS; maps=46; required outputs=11; all architectures=arm64
forbidden objects/units=[], forbidden files=[], parse/errors=[]
renderer probes: 37 PASS
installed data: 1181 exact paths/hashes/sizes; no extras/missing/changed
legal files: 62; texture credits: 34 exact
SPDX2.3: 1318 exact files / 13 packages; schema/references/hashes PASS
corresponding source: 9 complete components; required groups/files PASS
product overlays: 43; original PO files unchanged
rebrand footprint: 17 upstream files; separate scientific-feature footprint: 72
```

The default catalog has 62723 pinned Gaia DR3 G<=8 observations and exactly 70
selected pre-Hipparcos BSC factual observations, with attribution and reproducible
107-file generation. All 62793 native records, 2853 aliases, 820 required HR endpoints,
1395 constellation segments/2790 endpoints and 232 mixed-epoch segments pass.
Controlled default rendering changes 31797 pixels,
29212 outside the legend; only ShowStars changes.

The optional native flow exercises actual decline/accept, original-source network
download, unchanged terms SHA, private bundled conversion, local source/date/input/
output checksums and NOTICES, and visible actual About credit. It compares every
117955 usable original observation, including 4196 negative parallaxes and 67
measured-zero motion cases. Original epoch 1991.25 and V band remain distinct
from Gaia 2016/G. Optional-only rendering changes
37375 pixels,
34889 outside the legend,
with no duplicate Gaia/supplement. No optional input/catalog leaves the VM.
Parser 33, installer 29, terms 19, actual settings-frame 8 and free HR fallback 7
checks remain mandatory. The fixed 24-star comparison with accepted rc.1 passes:
max common-epoch separation 0.839106215 arcsec, V/V 0.05 and separate G/V 0.599.
Different epochs/BSC rounding and G/V passbands are explicitly documented.

All 60 retired legacy/NC/research star payloads and known duplicate hashes are
absent from candidate and source; the original optional 53 MB input is rejected
from distributed assets. Source contains the free inputs, manifests, recipe and
canonical identity consumer, with no committed generated star catalogs. The
new declarative terms file is readable, separately installed and hash-pinned;
no license scanner scope, rule or exception was relaxed.

Prepared assets are under `/Users/bino/cartes-work/sign/1.0.0-rc.5/arm64/prepared/`:

- `celeste-1.0.0-rc.5-macos-arm64-unsigned-legal.dmg` — unsigned LOCAL DMG, mounted read-only
  and checked for exact legal/credit bytes, GPL3 README and no NC observational payload.
  SHA256 `739bbfe78762da380e0ff160cfd9fac5e902a534b2cbf9a7e1e94357ebe1d16d`.
- `celeste-1.0.0-rc.5-source.tar.gz` — SHA256 `b59ead715cd95aae424a5b9505683ff8412fbd1801759c5ff0e10cd466ba3fe6`.
- `celeste-1.0.0-rc.5-macos-arm64-sbom.spdx.json` — unsigned candidate inventory; the existing final asset
  path regenerates it from the owner's exact signed/stapled tree.
- Complete notices and separate legal-text archive accompany the candidate.

Canonical identity unit SHA256: `67e6bb2bc0934491b04745d26e478e980268765004abcdaec7542cc9ccadbf97`.
No signing, notarization, final-verification, publishing, release creation or
third-party messaging occurred. Only cartes-build-* throwaway clones were removed;
golden/clean images remain.

## License scan summary and blockers

Actual [fork-main CI](https://github.com/pu-shd/celeste-archive/actions/runs/42828980941)
passes with the following explicit inventories:

| Scan | Files | Remaining findings | Errors | Release approved |
| --- | ---: | --- | ---: | --- |
| REUSE | 3647 | 501 recorded exceptions | 0 | false |
| ScanCode | 1071 | 62 exceptions; 316 raw / 254 documented interpretations | 0 | false |
| Installed data | 1181 | 133 other pending rights records | 0 | false |

[Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) closes the former default-star finding. [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109)/T13.4 remains blocked on the
other source/data rights reviews: application/libraries and base data are still
open, not blanket-approved. Existing bounded grant interpretations and remaining
exceptions are not new permissions. The release gate stays closed. See
[resolved star finding](../provenance/catalog-license-review.md),
[identity/footprint audit](../provenance/celeste-name-audit.md) and
[license findings](../licenses.md).

## Tasks completed and owner work left

Required Phases 0–1 work, separate clean-room specifications/reviews/implementations,
T8.4 replacements, native/data/toolchain work and permitted W13 compliance outputs
are complete. [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113) merged upstream 4.3-5056 and passed its full VM/native gate before
rebranding. W12 deferral is lifted: naming/URLs/bundle IDs, UI/About, private data
import, network identity, versioning, packaging and repository/integration-branch/
milestone rename are complete. Product identity stays in one unit; the upstream
rebrand footprint is explicitly bounded. T12.6 notices/CHANGES and original
scientific provenance/oracles remain unchanged. T3.2/T7.2/T8.2 were skipped by
owner decision. [Cartes #117](https://github.com/pu-shd/celeste-archive/issues/117) Gaia/optional original-source flow is complete.

Remaining items:

- **Blocked:** [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109)/T13.4, the explicit source/data rights reviews above. Positive
  grants/review or separately validated replacements are still required; none
  are inferred from a successful provisional build. No legal review was requested.
- **Owner review:** [Cartes #40](https://github.com/pu-shd/celeste-archive/issues/100) icon drafts and [Cartes #45](https://github.com/pu-shd/celeste-archive/issues/105) release notes/DMG README; About text
  also awaits visual review. Draft approval/final icon export are not claimed.
- **Owner publication:** [Cartes #47](https://github.com/pu-shd/celeste-archive/issues/107) stays open solely for release attachment; SPDX
  generation/schema/semantic/file validation and final inventory regeneration
  are implemented. No release/upload was created.
- **Manual retest:** [Cartes #114](https://github.com/pu-shd/celeste-archive/issues/116) original c71 exit was not reproduced or proven fixed.
  Mandatory clean-VM imported-profile checks and revision/early-exit diagnostics
  pass, but the owner must retest the reported symptom.
- **Before public release:** [Cartes #56](https://github.com/pu-shd/celeste-archive/issues/112) private-source credential governance; current
  read-only CI source access remains private-build infrastructure. No signing
  credentials enter build VMs or CI.
- **Owner stages:** candidate manual tests, signing, notarization, final verification
  and publication ([Cartes #50](https://github.com/pu-shd/celeste-archive/issues/110)). [Cartes #120](https://github.com/pu-shd/celeste-archive/issues/118)/W15 is explicitly queued after this handoff and
  was not started.

The retained Pascal Script runtime's unsupported arm64 native-call bridge and
Cocoa Header/ItemEnabled behavior remain documented. Passing compiler/direct
adapter vectors does not establish full script execution. Full offline wiki
content is absent from source inputs; available reference HTML and companion
help remain installed. No host/owner profile was accessed.

## Drafts awaiting owner review

- [Editable icon drafts](../../assets/icon-drafts/README.md): main/VarObs/CatGen,
  opaque full-bleed 1024px backgrounds for macOS 26+ squircle masking, no transparent
  padding; review assets, not installed production icons.
- [Canonical About strings](https://github.com/pu-shd/celeste-archive/blob/2f7d16f217d653b24bca39c63bf5a2dac0e1a94b/skychart/cu_branding.pas),
  with retained original authors and required Pascal Script credit; actual widgets pass.
- [Release notes](celeste-release-notes-draft.md) and
  [production-rendered DMG README](celeste-dmg-readme-draft.md).
- [Upstream message](celeste-upstream-message.md), **unsent**; no third party contacted.
- [T1.1 IPro memo](../provenance/turbopower-ipro.md): the MPL argument is not relied
  on; IPro was replaced.
- [T8.1 or-later memo](../provenance/indi-or-later.md), under the owner's bounded O4 choice.

## Exact next commands for the owner

Use the same Mac and retained c2 baseline/output roots:

```zsh
cd /Users/bino/Downloads/cartes
git switch celeste
git pull --ff-only origin celeste
V=1.0.0-rc.5
export CARTES_BUILD_BACKEND=vm
export CARTES_BUILD_ROOT=/Users/bino/cartes-work/build
export CARTES_SIGN_ROOT=/Users/bino/cartes-work/sign
export CARTES_STATE_ROOT=/Users/bino/cartes-work/state
export CARTES_VM_ROOT=/Users/bino/cartes-vm
export CARTES_VM_CPUS=8
export CARTES_VM_MEMORY_GB=16
CARTES_ENV_FILE=/dev/null ./scripts/test.sh --native --version "$V"
```

Answer the manual questions in the VM window. After manual acceptance, owner
signing/notary configuration and any clearance required by the unchanged gates,
the requested owner-only stage commands are:

```zsh
./scripts/sign.sh --version "$V"
./scripts/notarize.sh --version "$V"
./scripts/verify.sh --version "$V"
```

These commands were not run. This provisional candidate cannot be published
until the remaining rights and owner-only release conditions are resolved.

## Validation and retained failed attempts

461 source and 630 packaging local checks pass with zero skips, with container CI
and required lint/type/schema checks. Final review and post-merge CI links are
recorded in celeste-progress.md; the exact source-main workflow is above.
The complete normal VM/native gates and independent source/DMG/SPDX/maps/data/
legal/render proof pass for this exact candidate, rather than a patched prior build.

Retained failures explain the corrections without weakening gates: quoted ESA
terms in implementation code failed ScanCode, then moved to pinned declarative
metadata with policy/exceptions unchanged; actual settings Apply initially
restored a stale grid, corrected by native frame regression; sanitized fetch
lost the source-agent socket, corrected by narrow environment tests and a real
ref query; rc4 failed after all 15 About checks when Cocoa finalized a stale
queued sizing callback. Event-loop cleanup in the two short-lived fixtures
preserves all 15/13 assertions, then passed 40 native process exits and the final
normal build. No production/widgetset behavior or required test was removed.

Local failed/prototype/full-run logs and proof JSON remain under
`work/catoastro-execution/`. Build output, private research inputs, credentials
and environment files were not committed.
