# Recovery

For a machine wipe without retaining local workspaces or VMs, start with
[development recovery](development-recovery.md). It includes the candidate
catalog and the byte-pinned upstream-profile baseline prerequisite.

Every stage can be re-run after an interruption. Re-running discards later stages only;
earlier verified artifacts are reused if their hashes still match.

| Situation | What to do |
| --- | --- |
| Interrupted build | Re-run `build`. Lazarus is reused if its commit and compiler hash are unchanged. |
| `IntegrityError: … changed since it was recorded` | Something modified an artifact. Re-run the stage that produced it; do not edit state files. |
| `another operation holds the lock` | Another release command for this version is running. Lock files are released automatically when a process exits. |
| Interrupted notarization (Ctrl-C, sleep, network) | Re-run `notarize`. The saved submission ID is resumed; nothing is re-uploaded while the bytes are unchanged. |
| Notarization `Invalid` | Read `…/logs/notary-<key>-<id>.json`, fix the cause (usually an unsigned nested binary or missing hardened runtime), then re-run `sign` and `notarize`. Same bytes are never resubmitted. |
| Apple service outage | `notarytool wait` times out after 2 h; re-run `notarize` later. Check <https://developer.apple.com/system-status/>. |
| HTTP 401 from notarytool | The API key was revoked or expired. Create a new key and re-run `store-credentials` for `cartes-notary`. |
| Certificate expired or renewed | Update `CARTES_SIGN_IDENTITY` (new SHA-1), re-run `sign`. Already-notarized releases remain valid because signatures are timestamped. |
| Certificate compromised | Ask Apple to revoke it, issue a new one, and publish new versions; record the incident in `releases/`. |
| Interrupted publication | Re-run `publish`. Identical assets are skipped, missing ones uploaded, every asset re-downloaded and compared before the release leaves draft. |
| Conflicting asset on GitHub | Investigate; never delete published assets to make room. Issue `-c<N+1>`. |
| Defective release | Keep the old release and its evidence. Mark it in release notes, fix, and publish a new `-c<N>` version. |
| Upstream tag moved | `fetch` and `upstream-check` refuse to continue. Contact upstream; pin the new commit only through a reviewed PR. |
| Vendored binary hash changed | Upstream replaced a prebuilt library. Review the change, update `upstream.lock.json` in a PR. |
| Build account boundary check fails | Fix the account (remove admin, keychain items, credentials) before building; never bypass the check. |
| Build VM boundary check fails | Do not build. Re-create the golden image with `./scripts/vm.sh provision --force`; if it fails again, inspect with `--keep-failed` and the log in `$CARTES_VM_ROOT/logs/`. |
| Golden image provisioning fails | The partial VM is deleted automatically; re-run `./scripts/vm.sh provision`. Downloads resume and are re-verified. |
| Build interrupted with the VM running | Re-run `build.sh`; then `./scripts/vm.sh clean` removes any leftover `cartes-build-*` clone. |
