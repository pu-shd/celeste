# NavCeleste owner decisions

## Current authorization (2026-11-09, supersedes kickoff decisions below)

- Product NavCeleste; O2 clearance **cleared**; W12 deferral lifted.
- O9: rename only the fork to pu-shd/navceleste; pu-shd/cartes keeps its name.
  Packaging branch/milestone rename last in T12.8. The old fork name must never be reused.
- Bundle IDs: io.github.pu-shd.navceleste, .varobs and .catgen. Support/source
  requests: https://github.com/pu-shd/navceleste/issues.
- [Cartes #92](https://github.com/pu-shd/navceleste/issues/113) fully passed before rebranding as4.3-5056-c2. Use4.3-5056-cN provisional
  versions until T12.7 establishes product versioning.
- Central branding unit, translation overlays and a checked upstream-file
  footprint. Preserve T12.6 notices and CHANGES.md unchanged during rebranding.
- [Cartes #117](https://github.com/pu-shd/navceleste/issues/117) option1: measure Gaia gaps; only missing-star factual supplements, prefer
  documented US-government public domain, otherwise attributed BSC5 rows. No
  Hipparcos/Tycho-derived data in any shipped default or release/source asset.
- Icon, release-note and DMG README drafts await owner review. Upstream message
  remains unsent. W15/#120 is queued after this run; [Cartes #122](https://github.com/pu-shd/navceleste/issues/119) is due before handoff.
- Manual tests, signing, notarization, final verification, publishing and releases
  remain excluded. No third-party contact, host Keychain or signing/notary values.

## Historical kickoff decisions

Recorded 2026-11-08 from the execution instructions. These decisions override the
unresolved OWNER markers in the original plan and kickoff brief.

| ID | Authorized decision |
| --- | --- |
| O1 | `pu-shd/catoastro` exists, is private, and was empty at kickoff. Import the full `pchev/skychart` history at tag `4.3-5054`. Main bundle ID: `io.github.pu-shd.catoastro`; companions: `io.github.pu-shd.catoastro.varobs` and `io.github.pu-shd.catoastro.catgen`. Support, project contact and source requests: https://github.com/pu-shd/catoastro/issues. No separate website or email address was supplied. |
| O2 | Name clearance remains pending; use `catoastro` provisionally. Do not treat the name as cleared. |
| O3 | Replace IPro (T1.2); do not rely on MPL-2.0. Still write the T1.1 research memo. |
| O4 | Proceed with the plan's or-later interpretation (T8.1); skip T8.2. |
| O5 | Keep Pascal Script and add the required credit (T9.1). Skip T3.2 and T7.2. |
| O6 | Draft `docs/plans/navceleste-upstream-message.md` for Patrick Chevalley. Send nothing. |
| O7 | No legal review now. |
| O8 | Produce draft icons filling the macOS 26+ squircle, About box and release notes. Owner review remains pending. |
| T10.4 | Regenerate the Milky Way from Gaia DR3; do not seek permission for existing imagery. |
| Versions | Start at `4.3-5054-c2`, then `-c3`, etc., with `--provisional`. T12.7 will introduce catoastro versioning. |

## Scope and boundaries

The target is ready for manual testing, with Phases 0–2 and the allowed Phase 3
compliance work complete. Signing, notarization, verification, manual tests,
publishing and release creation are excluded from execution.

Never read `~/Documents/keys`, the host Keychain, or existing signing /
notarization credential values; never edit `.env`. Do not run `notarytool` or
sign with an identity. The owner clarified that the guest-only
`security find-identity` boundary check is authorized and required.
`CARTES_NOTARY_PROFILE` is unset. `CARTES_SIGN_ROOT` is an authorized output
directory path, not a credential. Use the VM backend; the user backend is
out of scope.

Packaging PRs target `pu-shd/cartes:catoastro`, created from `plan/catoastro`;
never push to `pu-shd/cartes:main`. Source PRs target `pu-shd/catoastro:main` and
merge only after the required gates pass. Contact is limited to `pu-shd` issues
and PRs. Clean-room work uses the three separate `codex exec` processes specified
by the owner; no implementation is authorized from a contaminated context.

Only `cartes-build-*` and `cartes-provision-*` VMs may be deleted. Golden and clean
images remain unless re-provisioned through the repository VM tooling.

## Evidence

At kickoff, `gh repo view pu-shd/catoastro --json name,isPrivate,defaultBranchRef`
reported `isPrivate: true` and an empty default branch; `git ls-remote` returned
no refs. Acceptance criteria for all 50 milestone issues were read and recorded
locally before changes. The baseline local suite passed 201 tests with no skips,
plus shellcheck, ruff, format, mypy, schema and lock validation.

See [navceleste-progress.md](navceleste-progress.md) for execution status. Name
clearance and final visual approval are still owner items; neither blocks the
authorized provisional work.
