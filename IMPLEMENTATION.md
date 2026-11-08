# Cartes du Ciel macOS release implementation plan

Status: Release tooling, tests, CI, and documentation implemented; native build not yet run. See [Implementation status](#implementation-status).

## Objective

Create the private GitHub packaging repository `pu-shd/cartes` that pins upstream SkyChart sources, validates changes in GitHub Actions, and drives native compilation, testing, signing, notarization, and publication on a local Mac. Developer ID private keys and Apple notarization credentials remain local. The Mac does not need to become a GitHub self-hosted runner.

The first milestone is a working unsigned Apple Silicon build from pinned sources. Release automation follows once that build and its dependencies are understood and tested. Only Apple Silicon (arm64) builds are produced; Intel macOS, universal binaries, and web, WSL, Windows, and Android application builds are out of scope. Linux is used only for CI validation.

“Local notarization” means submitting to Apple from the local Mac. It still requires network access; it does not require uploading private signing keys to Apple or GitHub.

## Existing patterns to reuse

- `../boxedmail/scripts/build-release.sh` and `../boxedmail/NOTARIZATION.md`: local Developer ID signing and Keychain-backed notarization credentials.
- `../nlcomposer/.github/workflows/release.yml`: pin source identities to exact commits and validate release ancestry.
- `../hfm-config/README.md`: separate credential-free validation from explicitly initiated privileged operations.
- `../StackImages/.github/workflows/ci.yml`: containerized tests invoked with `docker-compose` and explicit artifact checks.

Reuse these architectural patterns rather than copying scripts unchanged. In particular, the Cartes release flow must propagate pipeline failures, perform actual signature verification, and stop on unsuccessful notarization or Gatekeeper assessment.

## Release architecture

```text
Upstream change
    -> PR updates pinned release inputs
    -> Linux container CI validates and tests
    -> approved merge identifies candidate inputs
    -> local Mac fetches and builds without signing credentials
    -> native tests approve candidate
    -> local signing and Apple notarization
    -> verification of final package
    -> publication of exact verified bytes and matching source
```

Git records release inputs and nonsecret evidence. Release assets contain application packages and source archives. Keychain contains signing and notarization credentials. Compilation runs without access to signing or publication credentials.

## Phase 1 Establish the upstream build

Source repository: <https://github.com/pchev/skychart>.

Compilation documentation: <https://www.ap-i.net/skychart/en/documentation/installation_and_compilation_of_the_source_code>.

1. Select an upstream release or commit to package. Confirm which commit corresponds to the desired stable release rather than assuming the current branch head is appropriate.
2. Inspect upstream `buildpkg_macarm.sh`, `buildpkg_mac64.sh`, `install_darwin.sh`, and their dependencies.
3. Inventory required libraries, Lazarus components, catalogs, and runtime resources. Determine the actual dependencies at the selected commit; do not assume historical library lists remain accurate.
4. Establish compatible Free Pascal, Lazarus, Xcode Command Line Tools, and macOS SDK versions.
5. Build the application and required libraries for Apple Silicon.
6. Confirm that the bundle resolves runtime libraries within the distribution or supported macOS system locations, without depending on Homebrew paths or developer working directories.
7. Test launch and basic chart rendering on a Mac environment without the development toolchain.

Deliverable: documented, repeatable unsigned build and dependency inventory. Exact toolchain versions and required patches are outputs of this phase, not assumptions in this plan.

## Phase 2 Create the private packaging repository

The GitHub remote is `pu-shd/cartes` (<https://github.com/pu-shd/cartes>). Configure local `origin` as `git@github.com:pu-shd/cartes.git`. Keep the repository private initially. Target this repository for CI, upstream update PRs, release assets, and release records.

Keep upstream application changes as explicit patches when needed. A large maintained application fork is unnecessary for the initial implementation.

```text
cartes/
  README.md
  AGENTS.md
  example.env
  .gitignore
  upstream.lock.json
  toolchain.lock.json
  config/
    release.schema.json
    entitlements.plist
  patches/
  scripts/
    bootstrap.sh
    fetch.sh
    build.sh
    run.sh
    test.sh
    sign.sh
    notarize.sh
    verify.sh
    publish.sh
    release.sh
  tests/
    fixtures/
  releases/
  docs/
    build.md
    signing.md
    release.md
    recovery.md
  Dockerfile.tests
  docker-compose.yml
  .github/workflows/
    checks.yml
    upstream-check.yml
    release-validation.yml
```

Keep generated source checkouts, bundles, logs, databases, credentials, and build output out of Git. Ignore `.env*`, `node_modules`, `__pycache__`, `*.db`, and `build/`; ship `example.env` containing placeholders only. Never commit secrets, certificates with private keys, dumps, `CLAUDE.md`, or `.claude` content.

Creating the private GitHub repository and configuring its permissions are implementation tasks. Do not expose existing private project content when preparing this repository for possible public adoption.

## Phase 3 Pin and fetch release inputs

`upstream.lock.json` records repository URLs and full commit hashes for SkyChart and source dependencies. Downloaded resources have explicit URLs, versions, and SHA-256 hashes. Record licenses and the intended source of release data.

`toolchain.lock.json` records supported compiler, Lazarus, SDK, and packaging-tool versions. Record actual versions used in every build and reject unsupported combinations. Document how pinned toolchain installers or archives can be obtained.

Fetch logic must:

- Retrieve exact commits into a generated workspace.
- Verify downloaded archive hashes before extraction.
- Validate archive paths and reject traversal or unsafe links.
- Apply tracked patches in deterministic order.
- Reject missing inputs, unexpected modifications, and version substitutions.
- Avoid silently following branch heads.
- Preserve source snapshots for released versions so upstream changes or deletion do not prevent redistribution.

Configuration comes from validated environment variables and tracked nonsecret release inputs. Fail early on missing or invalid configuration. Do not source untrusted configuration as shell code or interpolate untrusted input into shell commands.

## Phase 4 Build and test without signing credentials

Scripts must be macOS zsh-compatible, use `set -euo pipefail`, validate their arguments, and report explicit success or failure. Make operations safe to retry. Provide `--dry-run` for operations affecting published releases or other production state.

Run compilation in a separate account or build environment without access to signing keys, notarization credentials, or publication credentials. Upstream compilation scripts execute code, so this boundary must be implemented and tested rather than achieved merely by omitting credential environment variables.

Produce an unsigned candidate bundle and a manifest of its contents. Transfer the tested candidate to a separate signing workspace. The signing stage must not invoke upstream compilation or application build hooks. Review and control the signing scripts themselves.

Build output includes:

- Application bundle and architecture inventory.
- Dependency and dynamic-library inventory.
- Upstream source and packaging commit identities.
- Actual toolchain versions.
- Build logs and native test results.
- Candidate manifest and hashes.

The local release command verifies a clean packaging checkout and passing required CI checks for its exact commit before release operations. Record this commit independently of any later commit that adds final release evidence.

## Phase 5 Add containerized CI and tests

Run Linux tests in a Docker container using `docker-compose`. Pin Docker base images to specific versions and digests, dependencies with lockfiles, and Actions to full commit hashes. If Python is used outside the container, use a per-project `.venv`; never install into system Python.

CI enforces:

- Lockfile and release-record schema validation.
- Formatting, linting, and applicable type checks, including ShellCheck for shell scripts and ruff plus mypy if Python is introduced.
- Shell syntax and script behavior checks.
- Fetching, archive validation, hash verification, packaging, release transitions, and publication tests.
- Source archive and license-notice completeness checks.
- Explicit test counts and outcomes; required skipped tests and empty test collections fail.

Use mocks where native deployment or Apple services cannot be modeled in Docker. Cover changed downloads, missing dependencies, wrong architectures, compiler failures within pipelines, invalid signatures, mismatched Team IDs, rejected notarization, missing staples, failed Gatekeeper assessment, conflicting release assets, and interrupted uploads.

When fixing bugs, first add a test that fails because of the bug. Keep changes focused and avoid mixing refactors with behavior changes.

Container tests cannot establish that the Cocoa application works. Native macOS tests remain a separate mandatory release gate, with explicit results recorded for each architecture published.

## Phase 6 Implement local signing and notarization

Use the local Keychain approach already established by Boxed Mail, with stricter release gates.

1. Require an explicitly selected signing identity and expected Team ID. Do not select the first available certificate.
2. Require an explicitly named notarization Keychain profile. A dedicated Cartes profile is preferable for clear configuration, without implying that profile names create credential isolation.
3. Validate the selected identity and notarization credentials before use. Do not print secrets or credential contents.
4. Inventory and sign nested libraries and helpers before signing the outer app. Avoid `--deep` for signing.
5. Enable hardened runtime and secure timestamps. Determine and test minimal required entitlements; do not copy Boxed Mail sandbox entitlements into SkyChart without evaluating compatibility.
6. Perform actual signature verification, including nested code and expected identity checks.
7. Submit to Apple, parse structured results, and require explicit `Accepted` status. Process exit status alone must not stand in for acceptance.
8. Save submission IDs and diagnostic logs, excluding credentials and personal data.
9. Staple and validate tickets on the intended distribution artifacts. Select and document the app and DMG notarization sequence during implementation.
10. Resume existing submissions after interruption instead of submitting duplicates unnecessarily.

No release may bypass required signing, notarization, ticket validation, or Gatekeeper checks. Consult Apple's current requirements during implementation: <https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution>.

## Phase 7 Track release state and evidence

Track local release progress explicitly:

```text
prepared -> built -> tested -> signed -> notarized -> verified -> published
```

Every stage validates prerequisites and relevant hashes. Changes to an earlier artifact invalidate dependent results. Signing and stapling legitimately change artifacts, so retain distinct candidate and final distribution hashes.

The nonsecret release record includes:

| Evidence | Recorded value |
| --- | --- |
| Packaging source | Exact Cartes commit |
| Application sources | Upstream and dependency commits and archive hashes |
| CI | Passing required run for the packaging commit |
| Native environment | Compiler, Lazarus, SDK, macOS, and architecture |
| Signing | Certificate fingerprint and Team ID |
| Notarization | Submission IDs and accepted results |
| Verification | Native tests, signature checks, ticket validation, and Gatekeeper results |
| Distribution | Final filenames, sizes, hashes, and publication URLs |

Record retries and completed stages so an interruption can resume safely. Use atomic state writes and prevent concurrent operations on the same release. Commit final nonsecret evidence under `releases/`; keep binary output in release assets. Compute final distribution hashes after signing, packaging, and stapling are complete.

## Phase 8 Verify and publish exact artifacts

Test installation and launch of the final distribution with quarantine intact in a clean Mac environment. Verify chart rendering, bundled resources, and the telescope interfaces included in the supported scope. Document any integration requiring hardware and use mocks for automated coverage while retaining explicit manual validation requirements.

Publish:

- Signed and notarized distribution package for each supported architecture.
- Complete matching source archive, patches, and relevant build scripts.
- Required license notices.
- Checksums and release evidence.
- Release notes identifying packages as independent macOS builds until endorsed by Patrick.

The publisher uploads the verified bytes without rebuilding or repackaging. Keep publication credentials separate from signing credentials. Support `--dry-run`, reject conflicting existing assets, and make retries safe. Download the published assets and compare their hashes before recording publication as complete.

Private release assets are suitable initially. Anyone receiving a binary must receive the applicable corresponding source and license rights; a private repository does not impose confidentiality on GPL copies. Review bundled library, documentation, image, and catalog terms individually. Guidance: <https://www.gnu.org/licenses/gpl-faq.html.en#GPLRequireSourcePostedPublic>.

## Phase 9 Automate upstream monitoring

Use a scheduled workflow to detect upstream changes and propose pin updates through a PR. It requires no Apple or signing credentials. If automated PR creation is enabled, give its GitHub token only the permissions needed for that operation; ordinary validation remains read-only.

Merging an update makes its inputs eligible for a local release. It does not trigger signing automatically. Initially the operator runs local commands; the Mac is not a self-hosted GitHub runner. A future local polling agent is optional and outside the first release scope.

Illustrative command interface to implement:

```zsh
./scripts/release.sh prepare --version <version>
./scripts/release.sh build --version <version>
./scripts/release.sh test --version <version>
./scripts/release.sh sign --version <version>
./scripts/release.sh notarize --version <version>
./scripts/release.sh verify --version <version>
./scripts/release.sh publish --version <version> --dry-run
./scripts/release.sh publish --version <version>
```

Individual scripts remain usable for diagnosis and recovery. Monitor every initiated GitHub workflow through completion and resolve failures before release.

## Phase 10 Complete the first release and document handoff

The first release is complete when:

- A clean checkout fetches the pinned sources and produces the supported Mac build.
- Container tests, lint, format, and applicable type checks pass with explicit results.
- Native tests pass for every published architecture.
- The build environment cannot access signing or publication credentials.
- Signing uses the intended identity and notarization is explicitly accepted.
- Tickets validate and the final downloaded application passes Gatekeeper and launch checks with quarantine intact.
- Published artifact hashes match verified local hashes.
- Matching source, license notices, and release provenance accompany the binaries.
- An interrupted notarization and publication can be resumed without rebuilding or replacing already approved artifacts unexpectedly.

Document recovery for interrupted stages, Apple service outages, credential expiration, certificate renewal, and defective releases. Preserve old release evidence and issue a new release version for corrections rather than silently replacing published bytes.

If Patrick adopts the builds, retain local key custody and the same release process. Agree who approves upstream versions, which signing identity users see, and who publishes. Change the distribution destination and move or contribute the packaging machinery as agreed. Public adoption must not require moving signing keys into GitHub.

## Implementation order

1. Prove an unsigned Apple Silicon build and identify exact dependencies.
2. Add input locks, validated fetching, and repeatable native build scripts.
3. Add container CI, mocked failure coverage, and native test reporting.
4. Establish the build and signing credential boundary.
5. Add signing, notarization, verification, and resumable release state.
6. Add source archives, publication, and final release evidence.
7. Run and verify the first independent release.
8. Add upstream monitoring.

No application build, repository creation, credential access, signing, notarization, or publication is performed by this document.

## Implementation status

Updated 2026-11-07. Scope decision: Apple Silicon (arm64) only.

### Implemented and tested

| Area | Where | Verified by |
| --- | --- | --- |
| Pinned inputs: SkyChart `4.3-5054` at `b2e4038f…`, vendored-binary hashes, license files, exclusions, license review | `upstream.lock.json`, `config/upstream.schema.json` | `cartes verify-inputs` against real upstream (passed locally); schema tests |
| Toolchain lock: FPC 3.2.2, Lazarus 4.8 at `62c14a4d…`, Xcode or Command Line Tools 27.2, SDK 27.2, macOS 27.0/27.2 (status `provisional`) | `toolchain.lock.json` | Lazarus tag resolved by `verify-inputs`; unsupported-combination tests |
| Fetch: exact commits, no hooks, ref-moved and dirty-tree rejection, hash-verified HTTPS downloads, traversal/link/device rejection, ordered patches, reproducible snapshots | `src/cartes/fetch.py`, `archives.py` | `tests/test_archives_fetch.py` |
| Build in a disposable macOS VM (default): pinned and signature-checked Tart, Apple IPSW checked against Apple's catalog SHA-1, unattended guest provisioning, golden image keyed on all inputs, per-build clone with no shares, guest boundary checks, hash-checked transfers, strict extraction, always-delete | `vm.py`, `vm/provision.sh`, `executor.py`, `scripts/vm.sh` | `tests/test_vm.py` (fake Tart, guest, and launcher) |
| Fallback: build as separate non-admin account with explicit minimal environment; boundary checks (identities, keychains, gh, ssh, notary profile, admin, sudo) | `build.py`, `boundary.py` | `tests/test_build_boundary.py` (mocked) |
| Candidate transfer, manifest, Mach-O architecture and linked-library policy, nonfree exclusion | `inventory.py`, `nativetest.py` | `tests/test_inventory_nativetest.py` |
| Native test reports with required checks (candidate and quarantined final) | `nativetest.py`, `scripts/run.sh` | report import tests |
| Explicit identity and Team ID, inside-out signing without `--deep`, strict verification | `sign.py` | `tests/test_sign_notarize.py` |
| Notarization: persisted submission IDs, resume, explicit `Accepted` from info and log (hash-matched), rejection is final, stapling and validation | `notarize.py` | notarization tests incl. interruption |
| Gatekeeper assessment, mounted-DMG comparison, source archive, notices, checksums | `gatekeeper.py`, `package.py`, `stages.py` | package and Gatekeeper tests |
| Resumable state with atomic writes, locking, hash checks, invalidation | `state.py` | `tests/test_state.py` |
| Publication: tag/commit check, conflict detection, draft-upload-download-compare-publish, dry run, evidence record | `publish.py`, `stages.py` | `tests/test_publish_gitcheck.py`, release schema tests |
| Clean checkout, merged-to-main, and required-CI gates | `gitcheck.py` | gate tests |
| Upstream monitoring with PR proposal | `upstream.py`, `.github/workflows/upstream-check.yml` | tag ordering and moved-tag tests |
| Container suite (ruff, mypy strict, ShellCheck, schemas, pytest; skipped/empty runs fail) | `Dockerfile.tests`, `docker-compose.yml`, `tests/run_checks.sh` | 166 tests pass locally and in the container |
| CI workflows, actions pinned to commit SHAs | `.github/workflows/` | `checks` and `release-validation` passed on GitHub |
| Documentation | `README.md`, `docs/*.md` | — |

### Phase 1 findings

See `docs/dependencies.md`. Notable: upstream vendors prebuilt OpenSSL and xplanet dylibs
whose corresponding source is not yet identified; `install_nonfree` installs a Windows
`quicksat.exe` and is excluded; skychart loads its dylibs by leaf name after `chdir`,
which must be confirmed under the hardened runtime; the build Mac's Command Line Tools SDK
link is broken, so the tooling uses `xcrun --sdk macosx` explicitly.

### Remaining (requires the operator)

1. Done on the operator's Mac (2026-11-07): golden image provisioned unattended and sealed;
   `boundary-check` passes all guest checks. First real run found and fixed three issues
   (macOS 27 Command Line Tools label, empty update catalog after first boot, unflushed
   final writes on forced power-off).
   FPC 3.2.2 cannot link Cocoa apps with the current Apple linker; the toolchain now builds
   FPC 3.2.3 from `fixes_3_2` in the golden image, with one BGRABitmap patch
   (`docs/dependencies.md`, "First native build").
2. First provisional build done (2026-11-07): `build.sh --version 4.3-5054-c1` succeeded
   in a throwaway clone of `cartes-golden-5977306eb2fd733b` (FPC 3.2.3, Lazarus 4.8,
   CLT 27.2, macOS 27.2): 1,258 files, 13 Mach-O, structural checks pass (required
   files, no nonfree content, all arm64, only bundle/system libraries). The automated part
   of the VM candidate test passes: skychart stays running in the guest's desktop and
   loads all five bundle dylibs plus the bundled OpenSSL. Next: the manual candidate
   questions (`./scripts/test.sh --native --version 4.3-5054-c1` in a Terminal), then
   mark `toolchain.lock.json` `verified` (done, PR #1). The final test in the clean VM
   found that the notarized app could not load its dylibs under the hardened runtime;
   fixed by `patches/0002-…` and confirmed with a Developer ID, hardened-runtime build.
3. Done: Developer ID identity `DA60E7B2…` (team `W7EJE9LZ23`) and the existing `notary`
   profile are configured in `.env`; signing and notarization of the provisional build
   succeeded (both submissions `Accepted`).
4. Resolve `license_review` items, especially xplanet and OpenSSL corresponding source.
5. Provisional build 4.3-5054-c1 completed every stage a provisional build can reach
   (2026-11-08): built in the VM, candidate test 9/9, signed (Developer ID, hardened
   runtime), notarized (app and DMG `Accepted`), verified (host checks plus the final test
   in the clean VM: quarantined DMG, Gatekeeper accepts DMG and app, all five bundle dylibs
   load, 7/7 manual checks, no crash reports, no developer tools). Next: the first real
   release from a clean `main` (`prepare` without `--provisional`), then publish after a
   dry run and commit its evidence.
6. Optionally add an `UPSTREAM_PR_TOKEN` secret so upstream-update PRs trigger CI
   (PRs opened with `GITHUB_TOKEN` do not), and require `lint-and-test` and
   `validate-inputs` in branch protection.
