# Repository consolidation acceptance — 2026-11-11

Subsequent owner decision, 2026-11-12: migrate Cartes records and retire that
repository. [The retirement handoff](cartes-retirement-handoff.md) and
[complete evidence index](../evidence/cartes/README.md) supersede instructions
below to retain Cartes for its old URLs. The original cutover evidence remains
historical; current tracking and evidence copies live in Celeste.

The active private repository is `pu-shd/celeste`. Application source stays
on `main`; packaging keeps its original layout on `packaging`. Source PRs target
`main`; packaging PRs target `packaging`. `pu-shd/cartes` remains private and
historical so its issues, PRs and evidence URLs continue to work.

## History and reviewed changes

The [history manifest](../provenance/repository-consolidation.json) records all
78 original Cartes branch tips. Each is an ancestor of packaging preservation
commit `6be158c5282ce5ecf511bbfe8bfeaad4b1915083`; its tree exactly equals the
accepted Cartes tree `02690c62c574a2b499b383be0400b9ba53455235`. Original Git
commit IDs and source/upstream tags are preserved. The layouts are separate
branches rather than moved directories or a rewritten common history.

- [Source bridge PR56](https://github.com/pu-shd/celeste-archive/pull/56) merged as
  `cb1bc9f4717a4d07cd05e4cbae99229dc67a85bf`.
- [Packaging PR57](https://github.com/pu-shd/celeste-archive/pull/57) merged as
  `32184222983e10eaac791356756e9b73ae1a73b4`. Its tree exactly matches reviewed
  build snapshot `5143adb789e57db247c0bbe7df61098b4ec4f3d7`.
- The packaging lock pins that exact source-main merge, using the same private
  repository HTTPS URL. Upstream remains `4.3-5056`; product remains rc.6.

## Authentication and CI evidence

Only the pinned-input verification step receives the default job-scoped
`GITHUB_TOKEN`, with `contents: read`. Git gets an environment-only HTTP header
restricted to the canonical HTTPS URL of its own repository. Tests reject
invalid context and prove no matching header goes to upstream or GitLab.
Nothing fetched executes on the host; no credentials enter guests, archives,
argv or persistent Git configuration. Operators use their existing SSH agent.
No repository was made public; no new secret, key, PAT or permission was added.

All four source gates passed on [merged main](https://github.com/pu-shd/celeste-archive/actions/runs/43104646425):
compliance, dependency locks, ScanCode and Linux ARM64 compile. All two packaging
gates passed on the [reviewed pin](https://github.com/pu-shd/celeste-archive/actions/runs/43104915250)
and [merged packaging](https://github.com/pu-shd/celeste-archive/actions/runs/43113415212).
Local source and packaging suites pass 469 and 715 tests respectively, with zero
skips, plus lint, types and schemas. Container test runners remain in CI.

The [manual detector run](https://github.com/pu-shd/celeste-archive/actions/runs/43113432789)
passed through the default-main bridge, checking out `packaging`. Its retained
artifact reports `update: false`, `notices: []` from base tag `4.3-5056`; no
upstream issue or merge was needed. The weekly Monday 06:17 UTC schedule and
manual dispatch use only default-token contents read/issues write and produce
issues, never PRs or merges. The default-main manual release-evidence bridge
also checks out packaging; PR release-record validation still checks its PR.

After those merged-branch checks passed, source deploy key `169332943`
(`cartes CI read-only Celeste source fetch`) and the Cartes Actions secret
`CELESTE_SOURCE_SSH_KEY` were deleted. API checks confirm no deploy keys on
Celeste and no custom Actions secrets in either repository. Both repositories
remain private. The stale local `catoastro-ci-readonly` key pair was already
removed and remains absent.

The [post-retirement manual CI](https://github.com/pu-shd/celeste-archive/actions/runs/43113902682)
passed both jobs, including real pinned-input fetch with no deploy key. Its
downloaded JUnit artifact contains 715 tests, zero failures/errors/skips, and
the recorded upstream fixture bytes exactly match the reviewed golden files.
The three superseded Cartes workflows (`checks`, `release-validation`,
`upstream-check`) are now `disabled_manually`. Their replacements remain active
in Celeste, including the weekly detector. [Cartes #56](https://github.com/pu-shd/celeste-archive/issues/112) is accepted on this evidence.

Initial attempts during the GitHub Actions outage are retained as historical
failures or orphaned queued records with no jobs. GitHub rejects force-cancel
of the three orphaned records with HTTP409. Fresh exact-head, merged-branch and
post-retirement runs above provide the actual successful acceptance; no check
result was fabricated or gate bypassed.

## Operator steps after cutover

1. Fetch private `pu-shd/celeste` and check out `packaging` for packaging
   work. Keep source worktrees on `main`; target the matching branch in PRs.
2. Follow [the upstream merge procedure](../upstream-merge.md) when the detector
   opens an issue. Mirror a whole upstream tag, review/scan and merge the source
   PR into `main`, then update the exact packaging pin through a `packaging` PR.
3. Require the existing four source and two packaging checks, full isolated VM
   build and automated native test. The automatic token needs no stored secret
   or cross-repository access; do not restore the retired deploy key.
4. Use the migrated Celeste records and central evidence index. Complete the remaining
   owner release steps below before any release work.

## Full VM and native acceptance

The normal isolated macOS ARM64 fetch/build and all seven automated native
checks pass on source `cb1bc9f` and packaging snapshot `5143adb`. They cover
launch, no crash report, existing-upstream-profile import, default rendering,
free-default catalog, actual optional catalog download/conversion, and pinned
HTTPS. OpenSSL's 4477 tests, four Cocoa icon restoration checks and five HTTPS
negative regressions pass. Temporary build/test VMs were removed; clean/golden
images and earlier accepted candidates remain intact.

Independent proof validates all 47 ARM64 maps, forbidden-unit checks, 1181 exact
installed data hashes, 1325 SPDX file records/13 packages, nine owned artwork
records and nine source components. Notices and CHANGES match the accepted
original rc.6 bytes; corresponding source contains the exact packaging snapshot.

Evidence root: `work/catoastro-execution/consolidation/` (ignored build output).

| Artifact | SHA256 |
| --- | --- |
| Corresponding source archive | `b22f92c0d434e4ff13ec6d050550b05eebc3bb1995e49cafa454110902080e32` |
| Native report | `4283d7adc40d73ccdfac15431637a403e79fc3af4fd4217f9d65e7974f2305ba` |
| SPDX SBOM | `e6dc45c5d23f7e274655190fb50e5ce72e78b428a00b906f385923e644804d40` |
| Icon manifest | `1db85d019f7a87cfdc6b698663b7c07054e1c2851ca5bbd2bdcb074f66832e9e` |

Candidate: `work/catoastro-execution/consolidation/sign/1.0.0-rc.6/arm64/candidate/Celeste`.
Detailed proof: `work/catoastro-execution/consolidation/consolidation-candidate-proof.json`.
Machine-readable CI/history/authentication receipts live under
`work/catoastro-execution/T13.2-56/`.

## Remaining release blockers

- [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109): remaining rights
  decisions. The current scans retain 501 REUSE and 62 ScanCode exceptions;
  installed-data provenance still has 133 pending records. No exception was
  approved or hidden by consolidation. Source scans pass their existing gates;
  this does not grant release approval.
- [Cartes #47](https://github.com/pu-shd/celeste-archive/issues/107): the validated SBOM is
  generated, but acceptance requires attaching it to a release. No release
  currently exists. Creating or publishing a release remains prohibited, so
  the attachment is pending the owner's release step.
- [Cartes #50](https://github.com/pu-shd/celeste-archive/issues/110): owner manual release
  approval and the signing, notarization, final clean-VM verification and
  publication stages remain unrun. These stages were outside this task.

The owner accepted automated evidence for [Cartes #114](https://github.com/pu-shd/celeste-archive/issues/116); [Cartes #40](https://github.com/pu-shd/celeste-archive/issues/100) and [Cartes #45](https://github.com/pu-shd/celeste-archive/issues/105) are also closed.
[Cartes #51](https://github.com/pu-shd/celeste-archive/issues/111) remains the umbrella tracker. Optional [Cartes #14](https://github.com/pu-shd/celeste-archive/issues/74), [Cartes #23](https://github.com/pu-shd/celeste-archive/issues/83) and [Cartes #25](https://github.com/pu-shd/celeste-archive/issues/85) are not required
consolidation work. No third party was contacted.
