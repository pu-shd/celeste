# Signing and notarization

Keys and notarization credentials stay in the operator's login keychain. Nothing here
runs in GitHub Actions and the build VM (or build account) has no access to them.

## Credentials

1. Install the **Developer ID Application** certificate (with private key) in the
   operator's login keychain.
2. Select it explicitly by SHA-1. The tooling never picks “the first” identity:

   ```zsh
   security find-identity -v -p codesigning
   # CARTES_SIGN_IDENTITY=<40-hex SHA-1>   CARTES_TEAM_ID=<10-char team>
   ```

   `sign` rejects identities that are not Developer ID Application certificates or whose
   team differs from `CARTES_TEAM_ID`.
3. Store an App Store Connect API key (preferred over an app-specific password, which
   Apple revokes on every Apple Account password change) under a dedicated profile:

   ```zsh
   xcrun notarytool store-credentials cartes-notary \
     --key ~/.appstoreconnect/private_keys/AuthKey_<KEYID>.p8 \
     --key-id <KEYID> --issuer <ISSUER-UUID>
   ```

   The profile name is configuration, not isolation: any process running as the operator
   can use it, which is why compilation runs as a different account.

## Sparkle update signing

Starting with `1.0.0-rc.13`, release verification also requires the Celeste
Sparkle Ed25519 key in the operator's login Keychain. The account and public
key are pinned in `config/sparkle-updates.json`. The release tooling checks
the Keychain public key before signing and verifies the signature on the
finished DMG. GitHub Actions and the build VM use public data only.

On a fresh signing Mac, restore the private key from the protected operator
backup using `generate_keys --account io.github.pu-shd.celeste.sparkle -f <backup>`.
Use the `generate_keys` tool in `prepared/sources/sparkle-runtime/bin`, extracted
from the pinned Sparkle 2.10.1 archive. Run it with the same account and `-p`
to verify that its public key matches the repository configuration.

## What the stages do

**sign** — copies the tested candidate into a fresh `signed/` directory, then signs
inside-out: standalone Mach-O files deepest first (Frameworks dylibs, `xplanet` and its
libraries, the five SkyChart dylibs), then each `.app`. Every signature uses
`--options runtime --timestamp`; executables get `config/entitlements.plist`. `--deep` is
never used for signing. Each item is then verified with `codesign --verify --strict` and
`codesign -dvv` (team ID, Developer ID authority, secure timestamp, hardened runtime),
plus a `--deep --strict` verification of each app.

**notarize** — the chosen sequence:

1. `ditto -c -k --keepParent` the signed folder and submit it. The submission ID is saved
   before waiting, so an interrupted run resumes the same submission.
2. Require `status == "Accepted"` from `notarytool info` **and** from the downloaded log,
   whose `sha256` must match the uploaded bytes. Exit status alone is never trusted.
3. Staple each `.app` and validate the tickets, so the apps work offline after install.
4. Create the DMG from the stapled folder, sign it, submit it, require acceptance, staple,
   and validate.

Rejected submissions are recorded; resubmitting the same bytes is refused. Notarization
logs are kept in `…/logs/` with only nonsecret fields.

**verify** — validates the DMG ticket, runs `spctl --assess` on the DMG
(`--type open --context context:primary-signature`) and on each app inside the mounted
DMG (`--type execute`), and requires `accepted` with `source=Notarized Developer ID`.
It compares the mounted contents with the stapled manifest and imports the final native
test report. For builds with Sparkle update signing, it signs the final DMG
with the pinned Sparkle tools and includes the verified signature in release evidence.

## Entitlements

`config/entitlements.plist` is intentionally empty: hardened runtime with no exceptions
and no App Sandbox. Add an entitlement only with a native test showing the failure it
fixes, and record the reason here. Candidates to evaluate in Phase 1 if launch fails:

| Symptom | Entitlement to evaluate |
| --- | --- |
| dylib fails library validation | first make sure it is signed with our team; only then `com.apple.security.cs.disable-library-validation` |
| FPC code needing writable+executable memory | `com.apple.security.cs.allow-unsigned-executable-memory` |

Apple reference: <https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution>.
