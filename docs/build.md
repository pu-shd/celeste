# Building

Build Celeste on an Apple Silicon Mac. Choose a backend with
`CARTES_BUILD_BACKEND`. Both keep signing keys, notarization credentials, and
GitHub tokens outside the build environment.

| Backend | Isolation | Setup |
| --- | --- | --- |
| `vm` (recommended) | Disposable macOS VM with its own disk, Keychain, and account | Automatic. Allow about 130 GB for first setup. |
| `user` | A separate non-administrator macOS account on the same Mac | Manual one-time account setup |

The tooling records the isolation checks and stops the build if a check fails.

## One-time setup (both backends)

```zsh
./scripts/bootstrap.sh --dev   # creates .venv from uv.lock; never system Python
cp example.env .env            # then edit; .env is gitignored
```

## VM backend

Requirements: an Apple Silicon Mac on macOS 27 or later (for automated guest
provisioning), and room under `CARTES_VM_ROOT` for the IPSW (about 26 GB), the golden image
(up to `disk_gb`, 100 GB, allocated sparsely), and one build clone at a time (copy on
write).

Set the four VM build roots in `.env` to absolute paths under the checkout’s
git-ignored `build/` directory. Replace `/absolute/path/to/checkout` with the
path printed by `pwd` in the packaging checkout.

```
CARTES_BUILD_BACKEND=vm
CARTES_VM_ROOT=/absolute/path/to/checkout/build/vm
CARTES_BUILD_ROOT=/absolute/path/to/checkout/build/compile
CARTES_SIGN_ROOT=/absolute/path/to/checkout/build/signing
CARTES_STATE_ROOT=/absolute/path/to/checkout/build/state
CARTES_VM_CPUS=8
CARTES_VM_MEMORY_GB=16
```

A fresh checkout has no `build/` directory. The scripts create their output
directories as needed. The first build or `./scripts/vm.sh provision` creates
the build image.

1. **Tart.** Downloads the pinned Tart release (`toolchain.lock.json` → `vm.tart`), checks
   its SHA-256, Developer ID Team ID (`9M2P8L4D89`), and Gatekeeper/notarization status,
   and installs it under `$CARTES_VM_ROOT/tools`. It does not touch Homebrew or your own
   Tart VMs: `TART_HOME` points at `$CARTES_VM_ROOT/tart`. Tart is licensed under
   FSL-1.1-ALv2, which permits internal use.
2. **macOS.** Downloads Apple's IPSW (`vm.ipsw`) with resume, checks it against the SHA-1
   published in Apple's IPSW catalog, and creates a VM from it.
3. **First boot.** Uses macOS 27 guest provisioning (`tart run --provisioning-opts`) to
   create the `cartes` account with a random password stored in
   `$CARTES_VM_ROOT/ssh/guest-password` (mode 0600) and to enable SSH. No Setup Assistant
   and no Apple Account.
4. **Access.** Installs a dedicated SSH key (`$CARTES_VM_ROOT/ssh/id_ed25519`) and pins
   the guest host key. The password reaches `sudo` only on stdin, never in a command line.
   SSH always runs with `-F /dev/null`, no agent, no forwarding.
5. **Toolchain.** Copies `vm/provision.sh` into the guest and runs it: Command Line Tools
   through `softwareupdate`, Homebrew from the pinned, hash-checked, notarized `Homebrew.pkg`
   (`vm.homebrew`), and `brew install fpc` as a bootstrap compiler. Then it builds the
   locked FPC (`fpc.git` in `toolchain.lock.json`, fetched by commit on the Mac) from
   source, installs it under `~/toolchain/fpc` with `/usr/local/bin` links and an
   `~/.fpc.cfg` naming the SDK, and uninstalls the bootstrap. The detected versions must
   match `toolchain.lock.json`.
6. **Lazarus.** Fetches the pinned Lazarus commit on the Mac (fetching only, no
   execution), copies the snapshot in, and builds `lazbuild`, the cocoa LCL, and the
   packages SkyChart links against, then checks that each unit directory exists.
7. **Seal.** Removes the provisioning files and the guest's passwordless `sudo`, shuts
   down, and saves the result as the golden image `cartes-golden-<key>`. `<key>` is a hash
   of every provisioning input (lock `vm` section, Lazarus commit, FPC version and
   commit, `vm/provision.sh`), so changing any of them provisions a new image on the next build.

A failed provisioning run deletes its partial VM (`--keep-failed` keeps it for
inspection; the log is in `$CARTES_VM_ROOT/logs/`).

Every build then:

1. clones the golden image (APFS copy on write) and boots it headless, with no `--dir`
   shares and NAT networking;
2. runs the guest boundary checks: it is a VM (`kern.hv_vmm_present=1`), the account is
   `cartes`, there is no shared-folder mount, `sudo -n` is denied, zero signing identities,
   no credential files (`gh`, App Store Connect, `.netrc`, git credentials, SSH keys), and
   the notarization profile is unusable;
3. checks the guest toolchain against the lock and against the golden image's record;
4. copies the prepared build input in (hash-checked on both sides), runs configure, make,
   and the install targets as in upstream's `buildpkg_macarm.sh`;
5. archives `Cartes du Ciel`, hashes it in the guest, copies it out, and extracts it with
   the strict archive checks (no links, devices, absolute paths, or `..`) into
   `$CARTES_BUILD_ROOT/<version>/arm64/staged`;
6. stops and deletes the clone, even on failure (`build.sh --keep-vm` keeps it).

Maintenance:

```zsh
./scripts/vm.sh status            # Tart path, current golden image, VMs
./scripts/vm.sh provision --force # rebuild the golden image
./scripts/vm.sh clean             # delete leftover build/provisioning clones
./scripts/vm.sh clean --goldens   # also delete golden images for old inputs
```

To move to a new macOS or tool version, update the `vm` section of `toolchain.lock.json`
(IPSW URL and SHA-1 from Apple's catalog, Tart or Homebrew release and SHA-256) and the
accepted versions, in a reviewed PR. The next build provisions a new golden image.

## User backend (fallback)

1. **Toolchain** (operator account):

   ```zsh
   xcode-select -p                        # Xcode 27.2 or Command Line Tools 27.2
   xcrun --sdk macosx --show-sdk-version  # 27.2
   brew install fpc uv                    # fpc 3.2.2
   ```

2. **Build account.** A standard account (not admin) that can also log in to a GUI
   session for candidate tests:

   ```zsh
   sudo sysadminctl -addUser cartesbuild -fullName "Cartes Build" -password -
   ```

   Do not sign it in to an Apple Account, add certificates to its keychain, or install
   `gh` credentials for it.

3. **Let the operator run commands as that account** without a password, and nothing more:

   ```zsh
   echo "$USER ALL=(cartesbuild) NOPASSWD: ALL" | sudo tee /etc/sudoers.d/cartes
   sudo chmod 0440 /etc/sudoers.d/cartes
   sudo visudo -c
   ```

4. **Workspaces.** The build root belongs to the build account; the signing and state
   roots belong to the operator and are not writable by the build account. The build
   account needs read access to the signing root's `prepared/` inputs (the tooling sets
   `0755`/`0644` on them) and the operator needs read access to the build root:

   ```zsh
   sudo mkdir -p /Users/Shared/cartes-build/home
   sudo chown -R cartesbuild:staff /Users/Shared/cartes-build
   sudo chmod 0755 /Users/Shared/cartes-build
   mkdir -p ~/cartes-work/{sign,state} && chmod 0711 ~ ~/cartes-work
   ```

   `chmod 0711 ~` lets the build account traverse to `~/cartes-work/sign` but not list
   or read anything else in the operator's home; the boundary check verifies that the
   keychains, `gh` configuration, `.ssh`, and App Store Connect keys stay unreadable.

5. Set `CARTES_BUILD_BACKEND=user`, `CARTES_BUILD_USER=cartesbuild`, and
   `CARTES_BUILD_ROOT=/Users/Shared/cartes-build` in `.env`.

## Verify the boundary

```zsh
./scripts/release.sh boundary-check --version 1.0.0-rc.9
```

Every check must report `pass`. With the VM backend this boots a clone of the golden image
(provisioning it first if needed), runs the guest checks, and deletes the clone.

## Development (provisional) build

Proves the toolchain and produces an unsigned candidate. Provisional builds skip the CI
and verified-toolchain gates and can never be published.

```zsh
./scripts/fetch.sh --version 1.0.0-rc.9 --provisional
./scripts/build.sh --version 1.0.0-rc.9
```

`fetch.sh` verifies that every pinned ref still resolves to the pinned commit, checks the
vendored-binary hashes and license files, applies `patches/` in order, and writes
reproducible snapshots. `build.sh` builds SkyChart in the isolated environment, copies the
result into `$CARTES_SIGN_ROOT/<version>/arm64/candidate/Celeste`, and records a
manifest, the boundary checks, and the actual toolchain versions. The full log is in
`…/logs/build.log`.

When a build and native test succeed with the locked versions, set `"status": "verified"`
in `toolchain.lock.json` in a reviewed PR.

## Native candidate test

Run the unsigned candidate in a disposable VM or the separate build account's
GUI session. The VM backend runs every check unattended.

```zsh
./scripts/test.sh --native --version 1.0.0-rc.9
```

The tooling checks isolation and the transferred candidate's hash. The
in-guest GUI checker then checks rendering, catalogs, planets, the Details
window, HTTPS, INDI and VarObs. See
[Automated GUI checks](release.md#automated-gui-checks). The tooling then
opens `Celeste.app` and checks that it runs for 20 seconds. It records loaded
bundle libraries and crash reports. It imports
`$CARTES_SIGN_ROOT/<version>/arm64/reports/native-candidate.json` and deletes
the VM clone.

`--automated-only` skips the GUI checks. The `tested` stage requires them.

### Test VM gets another VM's address

Each test clone gets a new random MAC address, and the vmnet DHCP server may
give it an address that a running VM outside `CARTES_VM_ROOT`'s clones already
uses. This can happen with a VM that has no lease in `/var/db/dhcpd_leases`.
SSH to the clone then reaches the wrong VM, and strict host-key checking fails
with `REMOTE HOST IDENTIFICATION HAS CHANGED` or `Connection reset`. The
pipeline stops safely. Stop the other VM, or wait until it stops, and rerun
the command. Do not relax host-key checking.

With the user backend, run `scripts/run.sh report candidate …` from a separate clone of
this repository in the build account's GUI session, then pass the report with
`--report`:

```zsh
./scripts/test.sh --native --version 1.0.0-rc.9 --report /Users/Shared/candidate-report.json
```

## Container tests

```zsh
./scripts/test.sh            # docker-compose, as in CI
./scripts/test.sh --local    # same checks in .venv
```


## Source license link-map evidence

Builds enable FPC `-Xm` ([compiler option reference](https://www.freepascal.org/docs-html/user/userap1.html)).
Before deleting the throwaway VM, the tooling copies generated maps into a
separate `linkmaps/` directory alongside the exported app. The app never contains
these evidence files. `cdc.map`, `varobs.map` and `catgen.map` are mandatory;
missing or ambiguous maps fail the build. The hash-checked export archive is
recorded as `link_map_archive` in build state.

Run the structural gate separately during remediation:

```zsh
.venv/bin/python -m cartes.linkmap \
  --maps "$CARTES_BUILD_ROOT/$V/arm64/staged/linkmaps" \
  --bundle "$CARTES_SIGN_ROOT/$V/arm64/candidate/Celeste" \
  --output "work/linkmap-$V.json"
```

A nonzero exit with forbidden units is expected until the corresponding source
remediation tasks land. Missing, empty or unparsed maps fail; dynamically loaded
`libgetdss.dylib` and `libplan404.dylib` are also checked in the app inventory.
This evidence command does not change any existing release gate. Every forbidden
finding must be resolved before release approval.


### Existing upstream profile regression

The candidate native test also creates a profile with the retained upstream
`4.3-5054-c2` candidate inside a clone of the clean test image. It requires a nonempty
`database/cdc.db`, removes the guest's generated INI to match issue [Cartes #114](https://github.com/pu-shd/celeste-archive/issues/116), and requires
both baseline and current application launches to survive 20 seconds. No host profile
is read, and no profile or database fixture is committed.

Keep the c2 candidate and its `candidate-manifest.json` under the configured signing
workspace. `config/upstream-profile-baseline.json` pins the complete manifest entries;
the test rechecks every installed baseline byte and mode before transfer. Missing or
changed baseline inputs fail the test. On a fresh machine, provision the clean
test image once with `./scripts/vm.sh provision --clean` before running the
automated native test.
Archived source builds stamp `revision.inc` from the provisional version and locked
fork commit, preserving its legal notices.


### HTTPS evidence required by the VM build

The source-built OpenSSL probe checks three immutable byte fixtures on independent
hosts with peer and hostname verification. At least one must match exactly; wrong
bytes or a certificate failure on any endpoint rejects the build. HTTP outages
receive at most four attempts with 5/20/60-second backoff. The log records every
endpoint, TLS/HTTP status, public diagnostic headers and up to 512 response bytes.

The build also runs five real loopback TLS cases inside its throwaway VM and
exports their JSON with `native-tests/https/live.json` and `cases.json`. Temporary
fixture keys and certificates stay in the guest outside the export. All exported
reports are revalidated; missing or skipped results fail. The candidate report
includes the required automated `network.https_pins` check alongside the existing
launch, crash and upstream-profile checks. Public fixtures are opaque byte pins,
not downloaded code or signature verification, and do not ship in the app.


### Canonical product identity and candidate versions

The preferred fork source defines all product identity in
`skychart/cu_branding.pas`; packaging reads its restricted constant expressions as
data and never executes that source on the operator account. Use `X.Y.Z` for stable
releases and `X.Y.Z-rc.N` for release candidates. The requested version, upstream lock and
canonical source must agree before a build proceeds. Bundle names, executables,
IDs and Apple version metadata are checked for all three applications before
manifest generation and native testing. Artifact names and the source-tar prefix
come from the same identity. The upstream compatibility/version include is retained
for importing existing SkyChart profiles.

The independent product uses `~/Library/Application Support/Celeste`. The
required existing-profile VM gate first declines then explicitly accepts import,
checks the real database and an owned user catalog, and compares the original
SkyChart profile's full file-kind/mode/hash snapshot before and after. The pinned
`4.3-5054-c2` baseline remains unchanged. The guest-built import test driver is
exported separately from the shipped candidate and is SHA-bound in build state.


## Consolidated private repository

Clone `pu-shd/celeste` with `--branch packaging` for this tooling. The source
branch remains `main` in the same private repository. CI input verification uses
its own read-only, short-lived default workflow token, with an environment-only
Git header restricted to that repository URL. Operator fetches retain existing
agent-only SSH access; build VMs receive neither token nor agent.
See [the migration record](provenance/repository-consolidation.md).
