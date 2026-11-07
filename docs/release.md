# Releasing

```text
prepared -> built -> tested -> signed -> notarized -> verified -> published
```

State lives in `$CARTES_STATE_ROOT/<version>/arm64/state.json` (atomic writes, exclusive
lock). Each stage checks that earlier stages completed and that their recorded files still
have the recorded hashes; re-running a stage discards every later stage.
`./scripts/release.sh status --version <v>` shows progress.

## Versions

`<upstream tag>-c<N>`, e.g. `4.3-5054-c1`. The upstream part must equal
`upstream_version` in `upstream.lock.json`. Corrections get a new `N`; published bytes
are never replaced. The GitHub release tag is `v<version>`.

## Steps

Prerequisites: `toolchain.lock.json` is `verified`; the packaging commit is merged to
`main`, the checkout is clean, and the required checks (`CARTES_REQUIRED_CHECKS`) passed
for that exact commit. `prepare` enforces all of this and records the commit.

```zsh
V=4.3-5054-c1
./scripts/release.sh prepare  --version $V
./scripts/release.sh build    --version $V
# candidate test in the build account's GUI session (docs/build.md), then:
./scripts/release.sh test     --version $V --report /Users/Shared/candidate-report.json
./scripts/release.sh sign     --version $V
./scripts/release.sh notarize --version $V --dry-run
./scripts/release.sh notarize --version $V
```

### Final native test (clean Mac, quarantine intact)

The final test runs on a Mac without Xcode, Command Line Tools, FPC or Lazarus (a clean
macOS VM is fine). Transfer the DMG so it receives a quarantine attribute (download it via
a browser, or AirDrop), then:

```zsh
spctl --assess --type open --context context:primary-signature -vv cartes-du-ciel-$V-macos-arm64.dmg
open cartes-du-ciel-$V-macos-arm64.dmg      # drag “Cartes du Ciel” to Applications
./scripts/run.sh report final "/Applications/Cartes du Ciel" cartes-du-ciel-$V-macos-arm64.dmg final.json
```

`run.sh` refuses a DMG without quarantine, then records `quarantine.present` and the
Gatekeeper assessments of the DMG and the installed app automatically, followed by the
launch check and the manual rendering, catalog, network and telescope confirmations.
Copy `final.json` back:

```zsh
./scripts/release.sh verify   --version $V --report final.json
./scripts/release.sh publish  --version $V --dry-run
./scripts/release.sh publish  --version $V
git switch -c release/$V && git add releases/$V && git commit -m "Release evidence $V"
```

Publication creates a draft prerelease on `pu-shd/cartes` targeting the packaging commit,
uploads the DMG, source archive, license notices and checksums, downloads every asset and
compares hashes, and only then publishes the release. Existing assets must be
byte-identical; anything else stops publication. Merge the evidence PR;
`release-validation` re-downloads the assets and compares them with the record.

## What a release contains

* `cartes-du-ciel-<v>-macos-arm64.dmg` — signed, notarized, stapled.
* `cartes-du-ciel-<v>-source.tar.gz` — upstream snapshots at the pinned commits
  (SkyChart and Lazarus), the packaging repository at the release commit (scripts,
  patches, locks), and license notices.
* `cartes-du-ciel-<v>-LICENSE-NOTICES.txt` and `…-SHA256SUMS.txt`.
* Release notes stating this is an independent macOS build, not endorsed upstream.

Anyone who receives a binary must also receive the corresponding source and license
rights; a private repository does not change that
(<https://www.gnu.org/licenses/gpl-faq.html.en#GPLRequireSourcePostedPublic>). Resolve
the open `license_review` items in `upstream.lock.json` (notably xplanet's source) before
distributing beyond the team.
