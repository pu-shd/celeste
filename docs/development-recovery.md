# Development after a machine reset

Application source is on `main`. Release tooling and this guide are on
`packaging` in [Celeste](https://github.com/pu-shd/celeste). Use these two
branches to resume development on a fresh machine.

Code development and container checks can resume from GitHub. Recreating the
complete native test environment also requires an upstream profile baseline:
see the explicit recovery limit below. A fresh machine recovery and a byte-exact
rebuild of the historical candidates have not been demonstrated.

## What survives

- Both Git histories, upstream tags, lockfiles, patches, approved artwork inputs,
  scientific input recipes, tests, build scripts and clean-room specifications.
- [All 93 recorded preparations](evidence/candidates/README.md), including incomplete
  attempts. The catalog's dated 2026-11-12 Git audit covers the first 92
  preparations: 92 packaging/harness commits and 81 application commits, all
  verified reachable from the published branch histories before the reset. A
  fresh bare clone from GitHub independently passed all 173 commit-ancestry
  checks without using this checkout's objects. The 93rd record,
  `upstream-4.3-5065/1.0.0-rc.7`, uses packaging `2a02170b` and source
  `22c3ea65`. Both commits were checked as reachable from a fresh clone when the
  record was added. The catalog includes input URLs/commits, archive and recipe hashes,
  lockfile hashes, generated-artifact identities, platform details and available
  native outcomes. It contains curated metadata, not raw state dumps or binaries.
- [Rights-review decisions and remaining work](plans/rights-review-handoff.md),
  with the path-level ledger and grant evidence on application `main`.
- [Migrated issues, PR evidence and CI archives](evidence/cartes/README.md).
  The durable private archive on issue #61 is separate from Actions artifact
  retention. Its tested restoration command is in that index.

The catalog's output hashes identify past artifacts. They do not supply their
bytes or assert that a new compiler run will reproduce them. Local logs, VM
images, generated profiles, private optional catalog downloads, native screenshots,
and intermediate research downloads will be lost. Their relevant accepted results
are summarized in the handoffs and catalog. No local file is an approval source
for unresolved licensing findings.

## Fresh installation

Use an Apple Silicon Mac. Install Git, GitHub CLI, Homebrew `uv`, and an ARM64
Docker environment with `docker-compose`. For macOS builds, follow the exact
host, disk and toolchain requirements in [build.md](build.md) and the selected
snapshot's `toolchain.lock.json`. Install the required Apple developer tools;
their availability is an external prerequisite, not bundled in this repository.
Authenticate to GitHub for pushing branches, merging pull requests and
publishing releases. Configure the Git signing identity used for release tags.
The current input locks use public sources.

```zsh
git clone --branch packaging git@github.com:pu-shd/celeste.git celeste
cd celeste
git worktree add --track -b main ../celeste-source origin/main
./scripts/bootstrap.sh --dev
./scripts/test.sh --local
./scripts/test.sh                       # ARM64 container checks used by CI
```

Keep application PRs targeted at `main` and packaging PRs at `packaging`.
The new clone's `main` is application source. To fetch SkyChart upstream changes
in that worktree, add `upstream` with
`git -C ../celeste-source remote add upstream https://github.com/pchev/skychart.git`.

For releases, restore the Developer ID Application certificate with its private
key, the App Store Connect notarization credentials and the existing Celeste
Sparkle private key. The Sparkle public key in the repository lets installed
copies verify updates. See [Signing setup](signing.md) for restoring and
checking these credentials on the new Mac.

In `../celeste-source`, the application gates are
`./scripts/test.sh --container`, `./scripts/scan.sh --container` and
`./scripts/compile.sh --container`, plus the dependency-lock job. They run
source tests, REUSE/data/footprint checks, ScanCode and Linux ARM64 compilation.
The exact CI setup, including comparison with the base exception inventories,
is in that branch's `.github/workflows/checks.yml`. Keep those comparisons when
reviewing changes; a scan passing its documented exceptions is not release clearance.

Create configuration from `example.env` and set paths for the new checkout.
A fresh checkout starts without `build/`. Tests and VM builds create their
output directories as needed. The VM can be provisioned from pinned inputs.
Code development needs no old `.env`, signing credentials or VM SSH key.
For the full release test, restore the
[profile migration fixture](#reconstruction-of-2026-11-30) separately.
For an unsigned development build, these nonsecret settings can instead be
exported from a terminal in the packaging checkout:

```zsh
export CARTES_ENV_FILE=/dev/null
export CARTES_BUILD_BACKEND=vm
export CARTES_BUILD_ROOT="$PWD/build/compile"
export CARTES_SIGN_ROOT="$PWD/build/signing"
export CARTES_STATE_ROOT="$PWD/build/state"
export CARTES_VM_ROOT="$PWD/build/vm"
export CARTES_VM_CPUS=8
export CARTES_VM_MEMORY_GB=16
export CARTES_GITHUB_REPO=pu-shd/celeste
```

`CARTES_SIGN_ROOT` is also the unsigned candidate output root; setting it does
not sign anything. Use a terminal without signing/notarization credentials.
Run `.venv/bin/python -m cartes verify-inputs` to fetch and validate the current
locked inputs. Missing downloads, moved refs and mismatched hashes must fail;
resolve them through a reviewed change, never by disabling validation.

## Recreate inputs and VMs

The current source tree retains the exact Gaia CSV, its density input, the
limited bright-star facts, identifiers, constellation inputs, approved SVGs,
texture inputs and their provenance. Do not replace these with a fresh live
query: ordering or service changes can change the bytes. Their manifests are
in `data/stars/`, `data/sources/`, `data/PROVENANCE.json` and `branding/` on `main`.
Original Hipparcos/Tycho observations used by the optional native test are
downloaded with the existing consent flow inside the disposable VM and are
never committed or shipped as default data.

`upstream.lock.json` pins ordinary external archives. Special formats name
versioned source-tree recipes: NAIF DE441 subsets and the fitted ephemeris use
`data/ephemerides/`; xplanet uses `data/native/xplanet-svn-r224.json`.
The packaging materializers reconstruct these while verifying their output
hashes. [The source planfit guide](https://github.com/pu-shd/celeste/blob/main/tools/data-pipeline/planfit/README.md)
documents the standalone ARM64 container path. Scratch scripts and cached
subsets from the old machine are not required by the current recipe.

Downloads still depend on their external hosts. The repository records their
locations and identities; it is not an offline mirror of Apple tools, NAIF
kernels or every third-party archive. If a URL disappears, locate identical
bytes and review the source change, or review a toolchain/input update. Never
silently accept different bytes under a historical hash.

Recreate both VM images with the selected packaging snapshot:

```zsh
./scripts/vm.sh provision
./scripts/vm.sh provision --clean
./scripts/vm.sh status
```

The first image includes the compiler; the clean test image does not. The scripts
create fresh VM-only access material. There are no host directory shares, bridged
networking or operator credentials in guests. Deleted images/caches are not an
input to provisioning. Images from a different toolchain are not interchangeable.

## Current work and historical candidates

The archived rights-review snapshot is **rights49 / 1.0.0-rc.6**:

| Role | Commit |
| --- | --- |
| Application source | `f7f41543fa96ce95d0ac373141f5afc4d804072a` |
| Packaging captured in corresponding source | `f17d7868bbff175dff56cfad9f1647fb5eacfb8f` |
| Accepted validation harness after retry fixes | `f2258245e09a443193bf78bd302146b8afa825dc` |

All seven automated native checks passed. The completed state stages were
`prepared` and `built`; manual acceptance and the release `tested` stage were
not completed. Its source archive and SBOM hashes, numerical/structural results
and retry explanation are in [the rights handoff](plans/rights-review-handoff.md)
and [candidate catalog](evidence/candidates/catalog.json).
The later tracking-only source pin `686b1048d231023293411150e765253ef7219dcc`
has passing source/packaging CI but has no newly claimed macOS candidate.
Use the current reviewed branches to continue development, rather than
treating an old accepted build report as evidence for new bytes.

For a historical investigation, select the catalog **record ID**, not just its
version: rc.6 has distinct icon, consolidation and rights-review candidates.
Check out its packaging commit in a separate worktree and inspect the matching
lockfiles and patches. The catalog's lock hashes and source snapshot hashes
identify the exact recorded inputs. Keep the original packaging build commit
separate from later harness-only changes. Retain the commit paths through Git
history, including the older `catoastro` name where historical tools require it.

Old locks may name the deleted repository or a moving `main` ref that no longer
points at the recorded source. Do not pretend a changed ref passed the old
check. Prepare a reviewed reconstruction branch that uses the preserved
Celeste commit and a stable matching ref, retaining all source hashes and
recording the transport/ref change. New outputs belong to that reconstruction,
with their own state and hashes. No byte-exact historical binary, source-tar
container or native screenshot reproduction is promised: timestamps, paths,
archive metadata, Apple tools and the runtime environment can affect them.

After selecting a snapshot and its canonical product version, the normal
unsigned build sequence is:

```zsh
./scripts/fetch.sh --version 1.0.0-rc.9 --provisional
./scripts/build.sh --version 1.0.0-rc.9
./scripts/vm.sh provision --clean
./scripts/test.sh --native --version 1.0.0-rc.9 --automated-only
```

To open the built candidate directly on this Mac, run:

```zsh
./scripts/run.sh launch "$CARTES_SIGN_ROOT/1.0.0-rc.9/arm64/candidate/Celeste"
```

The native command requires the baseline below. It records automated results
and intentionally leaves the manual release gate incomplete. Re-running it
does not inherit historical acceptance. Signing, notarization, final release
verification, publication and release creation are separate owner steps.

## Recovery limit: the upstream profile baseline

The existing profile regression requires the old **4.3-5054-c2** application,
not a database copied from the operator account. Its recorded inputs are:

- Packaging: `4a1946c8a103719c3ffe839d985b59e891b15fb9`.
- Upstream source: `b2e4038f70bdff0cf994846aea39dff2c05a03bc` (4.3-5054).
- Lazarus: `62c14a4d18c81f222127d42ce9b89b922c63fcbf`.
- Patches: `0001-bgrabitmap-qualify-gradient-direction.patch` and
  `0002-macos-load-bundle-libraries-from-appdir.patch`, in that packaging tree.
- Full installed-entry fingerprint:
  `f8cfa0fc1592c0dc83993f742819f379994f8a39104cd833b34610738ce44f73`,
  recorded for the original fixture. The current pin is in
  `config/upstream-profile-baseline.json`.

The original binary was local. The reviewed reconstruction and its recovery
archive are documented below. Code development, container checks, and ordinary
VM compilation can proceed without the native profile fixture.

To restore this prerequisite without keeping the old binary:

1. Reconstruct the c2 candidate in its own worktree/output roots using the
   historical packaging/toolchain locks and patches above. Use a disposable
   ARM64 VM; never run upstream application/build code in the operator account.
   Keep this unsigned and record any reviewed transport/toolchain changes.
2. Compute the new candidate manifest with the packaging inventory code, then
   compute SHA256 of its `entries` serialized with `sort_keys=True` and
   `separators=(",", ":")`. The catalog preserves the original manifest hash
   as well as the installed-entry pin. A matching pin and an independently
   rechecked candidate tree can satisfy the existing gate unchanged.
3. If the entries differ, investigate the difference and submit a packaging PR
   with the source/patch/toolchain evidence, new manifest identity and reason
   for replacing this fixture. Updating the pin requires review; do not edit it
   merely to silence the failure. Keep the original pin in history.
4. Put the reviewed candidate and manifest under
   `$CARTES_SIGN_ROOT/4.3-5054-c2/arm64/`, then run the complete native test in
   the clean test image. Require original-profile creation, a nonempty generated
   database, explicit decline/accept behavior, unchanged original bytes and
   successful candidate launch. Preserve fresh results before accepting the PR.

No profile fixture, database, missing-test skip or relaxed fingerprint is added
by this recovery documentation. This remains the known prerequisite after a wipe.

### Reconstruction of 2026-11-30

The original c2 binary was not available on the replacement operator Mac. It
was rebuilt unsigned in a disposable VM, using steps 1 and 2 above, from
packaging `4a1946c8` in its own worktree and output roots. The build input,
packaging snapshot, Lazarus snapshot and SkyChart snapshot hashes are
byte-identical to the original c2 record. The golden-image key
(`cartes-golden-5977306eb2fd733b`), file count (1258) and Mach-O count (13)
also match. The FPC compiler that the fresh golden image bootstraps from the
same pinned commit hashes differently (`32537e1f…` instead of `35cd94bd…`).
So the compiled Mach-O entries differ, and the installed-entry fingerprint is
`c546ef1e…` instead of `f8cfa0fc…`.

Following step 3, this reviewed replacement changes
`config/upstream-profile-baseline.json`. The catalog keeps the original pin
and records the replacement's inputs, reason and review link. The exact rebuild
is still unverified.

The reconstructed `candidate`, `candidate-manifest.json` and `logs` are kept
in the private repository `pu-shd/navceleste-archive` as
`profile-baseline-4.3-5054-c2.tar.xz` (SHA-256 `76ef4a8e…`; the full value
is in the catalog). The regenerable `prepared` inputs are omitted. Before
upload, a fresh clone of that repository was restored into an empty sign root
and passed the pin and tree check. Carry the archive file to the new machine
as a private backup. A copy of the archive is sufficient for the fixture
restore. To retrieve a copy from GitHub, clone `pu-shd/navceleste-archive`
with an account that can access it.

In the directory containing the archive, set `CARTES_SIGN_ROOT` to your new
signing workspace, then run:

```zsh
shasum -a 256 -c <<< "76ef4a8ee61211fa2c1f362cc7a0950f2734ac1a91d13c460e593dabd2314edb  profile-baseline-4.3-5054-c2.tar.xz"
mkdir -p "$CARTES_SIGN_ROOT"
tar -xpJf profile-baseline-4.3-5054-c2.tar.xz -C "$CARTES_SIGN_ROOT"
```

`tar -p` preserves the recorded file modes. The release gate checks those
modes and file hashes against the manifest. The fixture includes retired
upstream assets. Store it privately.

With the baseline restored, the native test needs no new reconstruction or
review. That repository also holds the rc.7 reports, logs and incoming-tag scan
evidence (`candidate-evidence-1.0.0-rc.7.tar.xz`), which the catalog record
references.

## Remaining project decisions

The [license review](https://github.com/pu-shd/celeste-archive/issues/109) records
source and data clearance and the candidate evidence for the packaging lock.
[#107](https://github.com/pu-shd/celeste-archive/issues/107) requires the SBOM
on an authorized release; [#110](https://github.com/pu-shd/celeste-archive/issues/110)
and [#111](https://github.com/pu-shd/celeste-archive/issues/111) track owner release
steps and acceptance. These decisions survive the reset in GitHub and are not
changed by passing a technical build. Follow the versioned clean-room operating
rules for any replaced code; local research downloads do not authorize a port.
