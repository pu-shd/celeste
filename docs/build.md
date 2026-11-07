# Building

Apple Silicon (arm64) only. Upstream build scripts run arbitrary code, so compilation runs
as a separate, non-administrator macOS account that cannot reach signing keys,
notarization credentials, or GitHub tokens. The tooling checks this boundary before every
build and refuses to build if any check fails.

## One-time setup

1. **Toolchain** (operator account):

   ```zsh
   xcode-select -p                      # full Xcode 27.2
   xcrun --sdk macosx --show-sdk-version  # 27.2
   brew install fpc uv                  # fpc 3.2.2
   ./scripts/bootstrap.sh --dev         # creates .venv from uv.lock; never system Python
   cp example.env .env                  # then edit; .env is gitignored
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

5. **Verify the boundary:**

   ```zsh
   ./scripts/release.sh boundary-check --version 4.3-5054-c1
   ```

   Every check must report `pass`: separate account, non-interactive `sudo`, not an
   administrator, no `sudo` for the build account, zero visible signing identities,
   operator secrets unreadable, and the notarization profile unusable.

## Development (provisional) build

Proves the toolchain and produces an unsigned candidate. Provisional builds skip the CI
and verified-toolchain gates and can never be published.

```zsh
./scripts/fetch.sh --version 4.3-5054-c1 --provisional
./scripts/build.sh --version 4.3-5054-c1
```

`fetch.sh` verifies that every pinned ref still resolves to the pinned commit, checks the
vendored-binary hashes and license files, applies `patches/` in order, and writes
reproducible snapshots. `build.sh` builds Lazarus (once per Lazarus commit and compiler
hash) and SkyChart as the build account, copies the result into
`$CARTES_SIGN_ROOT/<version>/arm64/candidate/Cartes du Ciel`, and records a manifest and
the actual toolchain versions. The full log is in `…/logs/build.log`.

When a build and native test succeed with the locked versions, set `"status": "verified"`
in `toolchain.lock.json` in a reviewed PR.

## Native candidate test

Log in to the build account's GUI session (fast user switching) and run:

```zsh
./scripts/run.sh report candidate \
  "$CARTES_SIGN_ROOT/4.3-5054-c1/arm64/candidate/Cartes du Ciel" \
  "$CARTES_SIGN_ROOT/4.3-5054-c1/arm64/candidate-manifest.json" \
  /Users/Shared/candidate-report.json
```

Run it from a separate clone of this repository in the build account (with its own
`./scripts/bootstrap.sh`), so untested code never runs with the operator's credentials.
Then, as the operator:

```zsh
./scripts/test.sh --native --version 4.3-5054-c1 --report /Users/Shared/candidate-report.json
```

## Container tests

```zsh
./scripts/test.sh            # docker-compose, as in CI
./scripts/test.sh --local    # same checks in .venv
```
