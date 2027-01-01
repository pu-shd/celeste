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

The test profiles carry Celeste's settings version, `cdcver` in
`skychart/cdc_version.inc`, from `PROFILE_CONFIG_VERSION` in
`src/cartes/config.py`. When an upstream merge raises `cdcver`, update the
constant in the same packaging change that moves the lock. `prepare` stops if
they differ. With an older version, Celeste treats each test run as an upgrade.
Startup then waits on the modal Release Notes window, and the native chart
checks see a 10×10 chart.

Use `<upstream>-c<N>` identifiers for historical evidence and baseline tests.
New artifacts use the product slug. Publish each release under `v<version>`
and keep published artifacts under their original tag.
Use the recorded source and packaging commits when rebuilding a past candidate.

The native test compares profiles with the retained upstream candidate named in
`config/upstream-profile-baseline.json`. A new release workspace does not have
it. Before `./scripts/test.sh --native`, copy
`<previous workspace>/signing/<baseline version>/` into `$CARTES_SIGN_ROOT/`.
Without it, the test stops with "missing retained upstream profile baseline
manifest". The test checks the copy against its pinned hash.

## Steps

Use a clean checkout of a commit that merged into `packaging`. The commit must
pass `CARTES_REQUIRED_CHECKS` and use a verified toolchain. Prepare records the
exact packaging commit. See the [build guide](build.md) and
[Keychain setup](signing.md) before preparing a release.

```zsh
V=1.0.1
./scripts/release.sh prepare  --version $V
./scripts/release.sh build    --version $V
./scripts/test.sh --native   --version $V     # unattended VM test (docs/build.md)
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
3. The in-guest GUI checker runs the checks in
   [Automated GUI checks](#automated-gui-checks). It records Gatekeeper's
   first launch of the quarantined app as `gatekeeper.first_launch`.
4. The tooling opens `Celeste.app`, checks the embedded Xplanet, records
   loaded libraries and crash reports, checks for developer tools, and
   assembles the release files.

Nobody needs to watch the VM. Use `--automated-only` to skip the GUI checks
on a tester build. The `verified` stage requires the GUI checks.

### Automated GUI checks

`test.sh --native` and `verify.sh` answer the former manual questions without
an operator. One checker, `src/cartes/guest/native_gui.zsh` with helpers in
`native_gui.js`, runs once inside the disposable VM and writes `report.json`.
It drives Celeste through Celeste's own command server on `127.0.0.1:3292`,
which only the throwaway test profile enables. The checker analyses the
pictures that Celeste writes with `osascript` in the guest. It counts windows
with `CGWindowListCopyWindowInfo`.

The host does not read the VM screen, send input, or forward ports. It copies
the checker in, starts it detached with `nohup`, polls for a `done` marker, and
copies back `report.json`, `evidence.tar`, and `run.log`. The tooling bounds
every SSH and SCP call to five minutes or less. Each guest command runs under
`/usr/bin/timeout` with stdin from `/dev/null`. The guest run stops after 900
seconds, and the host stops waiting 120 seconds later. A timeout fails the
affected checks. The evidence is in
`$CARTES_SIGN_ROOT/<version>/arm64/reports/native-{candidate,final}-gui/`.

| Check | How it is decided |
| --- | --- |
| `render.default_chart` | Saves the default chart as BMP, then redraws with stars, grid or labels turned off. It needs at least 200 point sources. Turning stars or grid off must change at least 1000 pixels, and labels at least 300. |
| `ephemeris.planets` | `FIND` positions for Mercury to Neptune must be within 0.3° of Keplerian positions at a fixed date. `SEARCH Jupiter` must agree with `FIND` within 0.01°. Jupiter must be the bright source near the centre of a 2° chart. |
| `catalog.stars` | Zooming from 30° to 3° on the Pleiades must raise the limiting magnitude, at least triple the star density, and show at least 50 sources. |
| `details.html` | `IDCENTER` on Jupiter opens the Details window, and the selection must be Jupiter. The pane image `tmp/info.png` must be fresh and not blank. The unified log must show that AppKit imported the pane's HTML. No AppKit HTML helper may touch `info.png`, by a load attempt or a sandbox `deny`. Something must read `info.png` after Xplanet writes it: the file's access time must pass its modification time. A fixed app loads the thumbnail itself. In the 1.0.3 candidate, AppKit's sandboxed importer is refused the file (issue #47), so this check fails there. |
| `xplanet.planet_image` | `PLANETINFO 6` (View › Solar System Information › Jupiter) must open a window. Its Xplanet picture must show a lit disc of at least 9 pixels at the centre. The Details pane thumbnail must also load, so this check also fails on 1.0.3. |
| `network.https_download` | A DSS request for M42 must download a FITS file over HTTPS from SkyView. The file must start with `SIMPLE` and its centre must be within 0.2° of M42. |
| `telescope.indi_or_ascom_dialog` | `CONNECTTELESCOPE` must open the telescope settings window, and Celeste must keep answering. |
| `dss.html_dialog` | With an unreachable DSS server, Celeste must write an HTML status page and show a dialog. Celeste must keep answering and must not write a crash report. |
| `launch.varobs` | The VarObs app (Tools › Variable star observation) must start and show a window for 10 seconds. |
| `gatekeeper.first_launch` | Final test only, see the next section. |

In the final test of 1.0.3, the approved quarantined copy showed no sandbox
denial, and the thumbnail was read, so `details.html` passed there. The
candidate test, which runs the app without quarantine, shows the denials. The
check fails closed in both cases. It needs positive evidence that the pane
read the picture.

Some parts are still not checked. The checker does not click links, select or
copy text, or scroll in the Details window, because it sends no input events.
It cannot read window titles or dialog text, because the test image does not
grant Screen Recording. It counts windows and uses the files that Celeste
writes instead.

#### Prompts in the VM

Nobody can answer a dialog in the VM. While the checker waits for Celeste, and
before each check, it looks for windows from the agents that show blocking
prompts: `CoreServicesUIAgent` (Gatekeeper), `UserNotificationCenter`,
`universalAccessAuthWarn`, `SecurityAgent` and `coreautha`. If it finds one, it
fails every remaining check at once. The failure names the window owner and
size and the matching `syspolicyd` log lines, for example `Prompt shown (5, 0),
waiting for response`. The checker does not use System Events, because asking
it for window text raises an Automation consent prompt.

The checker quits Celeste with the command server's `SHUTDOWN`, the same path
as File › Quit. Celeste 1.0.3 can crash when it gets `SIGTERM`. That crash
report would fail `no_crash_report` and show a "quit unexpectedly" prompt.

The final test installs a quarantined copy of the app, so Gatekeeper's
first-launch prompt is expected. The host records `spctl` verdicts for the
quarantined DMG and app before anything runs. The checker then sets the
user-approved flag in the quarantine record, the same flag that clicking
**Open** sets, and opens the app once. If the app opens, `gatekeeper.first_launch`
passes. If the prompt still appears, the checker records it and ends the held
app process. This withdraws the prompt without an answer. The checker then
removes the quarantine attribute for the GUI checks, and the check detail says
so. If the prompt stays on screen, every check fails.

If you test without the VM backend, use a clean Mac or VM. Download the DMG in
a browser or use AirDrop to apply quarantine. Run the following commands there.

```zsh
spctl --assess --type open --context context:primary-signature -vv celeste-$V-macos-arm64.dmg
open celeste-$V-macos-arm64.dmg      # drag Celeste.app to Applications
./scripts/run.sh report final "/Applications/Celeste.app" celeste-$V-macos-arm64.dmg final.json
```

`run.sh` requires quarantine. It records Gatekeeper and launch checks. Without
the VM, it still asks the questions about rendering, catalogs, HTTPS, and
telescope setup. Copy `final.json` back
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
refreshes the Sparkle appcast. [Celeste 1.2.0 release notes](release-notes/1.2.0.md)

The appcast lists a release with an install button only after its evidence PR
merges, because the Sparkle signature comes from `releases/$V/arm64.json`.
Until then each feed keeps offering the newest release that Sparkle can install
in place. Users see "up to date" rather than a "Learn More" link that hides an
older installable update. A feed carries an announcement-only entry only when
no release in it can be installed.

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
