# Release Celeste

```text
prepared -> built -> tested -> signed -> notarized -> verified -> published
```

Each stage checks the earlier stages and their artifact hashes. Rerunning a
stage clears all later stages. The state file uses an exclusive lock and
atomic writes. Run `./scripts/release.sh status --version <v>` to see progress.
State lives at `$CARTES_STATE_ROOT/<version>/arm64/state.json`.

## Versions

Use `X.Y.Z` for stable releases and `X.Y.Z-rc.N` for release candidates
with a counter from 1 to 255. In `skychart/cu_branding.pas`, set the product
version, Apple short version (`X.Y.Z`), and build version (`X.Y.Z` for stable
releases or `X.Y.ZfcN` for candidates). The requested version and upstream
lock must match that unit. The product version appears in filenames, About,
startup logs, and the network identity. Profile compatibility follows the
upstream settings schema. Increment the version for each corrected build.

Use `<upstream>-c<N>` identifiers for historical evidence and baseline tests.
New artifacts use the product slug. Publish each release under `v<version>`
and keep published artifacts under their original tag.
Use the recorded source and packaging commits when rebuilding a past candidate.

## Steps

Use a clean checkout of a commit that merged into `packaging`. The commit must
pass `CARTES_REQUIRED_CHECKS` and use a verified toolchain. Prepare records the
exact packaging commit. See the [build guide](build.md) and
[Keychain setup](signing.md) before preparing a release.

```zsh
V=1.0.1
./scripts/release.sh prepare  --version $V
./scripts/release.sh build    --version $V
./scripts/test.sh --native   --version $V     # VM window; answer the questions (docs/build.md)
./scripts/release.sh sign     --version $V
./scripts/release.sh notarize --version $V --dry-run
./scripts/release.sh notarize --version $V
```

### Verify the notarized DMG

Run the final test in Terminal with the VM backend.

```zsh
./scripts/verify.sh --version $V
```

The tooling checks the tickets, Gatekeeper, and DMG contents on the host. It
then creates a `cartes-clean-<key>` VM from the pinned macOS image. You can
provision it first with `./scripts/vm.sh provision --clean`. The VM has a test
account and SSH. Keep Xcode, Command Line Tools, Homebrew, FPC and Lazarus out
of the test system.

1. The tooling transfers the DMG, checks its hash, and applies quarantine.
2. Gatekeeper assesses the DMG and the app copied into `/Applications`.
   From rc.10, the VM copies only `Celeste.app` from the mounted image.
3. The tooling opens `Celeste.app` and clicks **Open** in the Gatekeeper
   prompt on the VM display.
4. The GUI checks run without questions (see
   [native-gui-checks.md](native-gui-checks.md)). Screenshots go to
   `reports/native-final-ui/`. The tooling records loaded libraries and crash
   reports, checks for developer tools, and assembles the release files.

Use `--launch-only` (old name `--automated-only`) for Gatekeeper and launch
checks on a tester build. The `verified` stage requires the GUI checks too.

If you test without the VM backend, use a clean Mac or VM. Download the DMG in
a browser or use AirDrop to apply quarantine. Run the following commands there.

```zsh
spctl --assess --type open --context context:primary-signature -vv celeste-$V-macos-arm64.dmg
open celeste-$V-macos-arm64.dmg      # drag Celeste.app to Applications
./scripts/run.sh report final "/Applications/Celeste.app" celeste-$V-macos-arm64.dmg final.json
```

`run.sh` requires quarantine. It records Gatekeeper and launch checks and asks
about rendering, catalogs, HTTPS, and telescope setup. This is the only manual
path left. Copy `final.json` back
to the Mac that prepared the release.

```zsh
./scripts/release.sh verify   --version $V --report final.json
./scripts/release.sh publish  --version $V --dry-run
./scripts/release.sh publish  --version $V
git switch -c release/$V && git add releases/$V && git commit -m "Release evidence $V"
```

Run publication when the repository owner approves it. The tool stages a
draft for the packaging commit in `pu-shd/celeste`. It uploads the release
files and checks their hashes after downloading them before publishing. Any
conflicting existing file stops publication. Merge the evidence PR so
`release-validation` can check the published files against the record.

Use the reviewed Markdown as the GitHub release body. For an existing release,
set the body with `gh release edit "v$V" --repo pu-shd/celeste --notes-file "$NOTES"`,
where `NOTES` points to the approved file. Publishing or editing the release
refreshes the Sparkle appcast. [Celeste 1.0.3 release notes](release-notes/1.0.3.md)

## What a release contains

From rc.10, install by dragging `Celeste.app` to Applications. The bundle
contains catalogs and notices in Resources, libraries in Frameworks, and
VarObs, CatGen and Xplanet in Helpers. Preferences and user catalogs stay
in Application Support. Earlier candidates use the original folder layout.

- The signed, notarized, and stapled `celeste-<v>-macos-arm64.dmg`
- `celeste-<v>-source.tar.gz` with pinned source snapshots, packaging scripts,
  patches, lockfiles, and notices
- The license archive, license notices, SPDX inventory, and SHA-256 checksum list
- Release notes that identify Celeste as an independent fork and credit SkyChart

Provide the corresponding source and license notices alongside the DMG,
including when you send a candidate to testers. Check `license_review` in
`upstream.lock.json` for approvals and their evidence.
[GNU GPL distribution FAQ](https://www.gnu.org/licenses/gpl-faq.html.en#GPLRequireSourcePostedPublic)

Release evidence records the app name, slug, versions, three bundle IDs, and
branding unit SHA-256. Set `CARTES_GITHUB_REPO=pu-shd/celeste` when operating
from the `packaging` branch.
[Repository history](provenance/repository-consolidation.md) ·
[Release notes template](plans/celeste-release-notes-draft.md) ·
[DMG README template](plans/celeste-dmg-readme-draft.md)
