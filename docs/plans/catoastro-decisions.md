# catoastro owner decisions

Recorded 2026-11-08 from the execution instructions. These decisions override the
unresolved OWNER markers in the original plan and kickoff brief.

| ID | Authorized decision |
| --- | --- |
| O1 | `pu-shd/catoastro` exists, is private, and was empty at kickoff. Import the full `pchev/skychart` history at tag `4.3-5054`. Main bundle ID: `io.github.pu-shd.catoastro`; companions: `io.github.pu-shd.catoastro.varobs` and `io.github.pu-shd.catoastro.catgen`. Support, project contact and source requests: https://github.com/pu-shd/catoastro/issues. No separate website or email address was supplied. |
| O2 | Name clearance remains pending; use `catoastro` provisionally. Do not treat the name as cleared. |
| O3 | Replace IPro (T1.2); do not rely on MPL-2.0. Still write the T1.1 research memo. |
| O4 | Proceed with the plan's or-later interpretation (T8.1); skip T8.2. |
| O5 | Keep Pascal Script and add the required credit (T9.1). Skip T3.2 and T7.2. |
| O6 | Draft `docs/plans/catoastro-upstream-message.md` for Patrick Chevalley. Send nothing. |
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

See [catoastro-progress.md](catoastro-progress.md) for execution status. Name
clearance and final visual approval are still owner items; neither blocks the
authorized provisional work.
