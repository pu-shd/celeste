# Releasing

```text
prepared -> built -> tested -> signed -> notarized -> verified -> published
```

State lives in `$CARTES_STATE_ROOT/<version>/arm64/state.json` (atomic writes, exclusive
lock). Each stage checks that earlier stages completed and that their recorded files still
have the recorded hashes; re-running a stage discards every later stage.
`./scripts/release.sh status --version <v>` shows progress.

## Versions

Product candidates use `1.0.0-rc.N`, with counters1..255. The canonical fork
`skychart/cu_branding.pas` defines the product version, numeric Apple short version
(`1.0.0`), final-candidate build version (`1.0.0fcN`) and separate upstream
source version (`4.3-5056`). Preparation fails unless the requested version and
locked upstream both match that unit. The product version is used in filenames,
About, startup evidence and network identity; upstream settings-schema versions
stay unchanged. Corrections get a new counter and reviewed fork commit.

Historical `<upstream>-c<N>` builds remain readable for retained evidence and
baseline tests. They cannot substitute for a versioned product candidate. Artifact
prefixes come from ProductSlug in the canonical unit. Published bytes are never
replaced. The GitHub release tag is `v<version>`; creating a release remains a
separate owner action.

## Steps

Prerequisites: `toolchain.lock.json` is `verified`; the packaging commit is merged to
`packaging`, the checkout is clean, and the required checks (`CARTES_REQUIRED_CHECKS`) passed
for that exact commit. `prepare` enforces all of this and records the commit.

```zsh
V=1.0.0-rc.1
./scripts/release.sh prepare  --version $V
./scripts/release.sh build    --version $V
./scripts/test.sh --native   --version $V     # VM window; answer the questions (docs/build.md)
./scripts/release.sh sign     --version $V
./scripts/release.sh notarize --version $V --dry-run
./scripts/release.sh notarize --version $V
```

### Final native test (clean Mac, quarantine intact)

With the VM backend this is automatic. Run in your own Terminal (it asks questions):

```zsh
./scripts/verify.sh --version $V
```

It first checks the stapled tickets, Gatekeeper, and the DMG contents on this Mac (reading
only), then boots a clone of the **clean test image** (`cartes-clean-<key>`: the same macOS
IPSW with only the test account and SSH; no Command Line Tools, Homebrew, FPC or Lazarus;
created automatically the first time, or with `./scripts/vm.sh provision --clean`) with a
window, and:

1. copies the DMG to `~/Downloads` in the guest (hash-checked) and gives it the quarantine
   attribute a browser download gets; `quarantine.present` must pass;
2. requires Gatekeeper to accept the DMG (`gatekeeper.assess_dmg`), mounts it read-only,
   copies “NavCeleste” to `/Applications` (quarantine kept, as Finder would), and
   requires Gatekeeper to accept the installed app (`gatekeeper.assess_app`);
3. opens `skychart.app`. On first launch macOS may ask whether to open an app downloaded
   from the internet: click **Open** in the VM window (the launch waits up to 3 minutes);
4. records which bundle libraries the hardened, notarized app loaded, asks the manual
   questions, collects crash reports, records whether any developer tools are present
   (the import refuses a final report from a machine with them), and assembles the
   release assets.

`--automated-only` runs everything except the questions; the stage then does not complete.

Without the VM backend, use a Mac without Xcode, Command Line Tools, FPC or Lazarus (a
clean macOS VM is fine). Transfer the DMG so it receives a quarantine attribute (download it via
a browser, or AirDrop), then:

```zsh
spctl --assess --type open --context context:primary-signature -vv navceleste-$V-macos-arm64.dmg
open navceleste-$V-macos-arm64.dmg      # drag “NavCeleste” to Applications
./scripts/run.sh report final "/Applications/NavCeleste" navceleste-$V-macos-arm64.dmg final.json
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

Publication creates a draft prerelease on `pu-shd/navceleste` targeting the packaging commit,
uploads the DMG, source archive, license notices and checksums, downloads every asset and
compares hashes, and only then publishes the release. Existing assets must be
byte-identical; anything else stops publication. Merge the evidence PR;
`release-validation` re-downloads the assets and compares them with the record.

## What a release contains

* `navceleste-<v>-macos-arm64.dmg` — signed, notarized, stapled.
* `navceleste-<v>-source.tar.gz` — upstream snapshots at the pinned commits
  (SkyChart and Lazarus), the packaging repository at the release commit (scripts,
  patches, locks), and license notices.
* `navceleste-<v>-LICENSE-NOTICES.txt` and `…-SHA256SUMS.txt`.
* Release notes stating this is an independent macOS build, not endorsed upstream.

Anyone who receives a binary must also receive the corresponding source and license
rights; a private repository does not change that
(<https://www.gnu.org/licenses/gpl-faq.html.en#GPLRequireSourcePostedPublic>). Resolve
the open `license_review` items in `upstream.lock.json` (notably xplanet's source) before
distributing beyond the team.


## Owner review drafts

The [release notes](plans/navceleste-release-notes-draft.md) and
[DMG README](plans/navceleste-dmg-readme-draft.md) are drafts, rendered from the
same canonical identity as the candidate. Icon and About review remain separate
owner items. This run stops before manual acceptance, signing, notarization,
verification, publication or release creation.

Product release evidence additionally requires the canonical name/slug, product
and upstream versions, three bundle IDs and the branding-unit SHA-256. All existing
CI, native, signing, notarization and distribution evidence requirements remain.

The active packaging branch is `pu-shd/navceleste:packaging`. Set
`CARTES_GITHUB_REPO=pu-shd/navceleste` in the operator environment; the existing
private `.env` is not modified by migration. Historical Cartes evidence remains
at its original URLs. No release is authorized by this repository consolidation.
