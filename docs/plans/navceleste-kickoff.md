# NavCeleste execution brief

Current run: resume from navceleste-progress.md and navceleste.md. [Cartes #92](https://github.com/pu-shd/navceleste/issues/113) is accepted
on4.3-5056-c2; W12 and T10.8 are authorized. O2 is cleared; rename only the fork.
Follow navceleste-decisions.md and the central branding/overlay/footprint rules.
The following original kickoff instructions are historical; do not restart
completed tasks or treat the superseded O1/O2/W12 stops as current blockers.

## Historical kickoff brief

Paste this into a long-running agent or the orchestrator of an agent pool.

---

You are executing `docs/plans/navceleste.md` on branch `plan/catoastro` of `pu-shd/cartes`.
Read it fully before acting, then read `docs/licenses.md`, `AGENTS.md`, `README.md`,
`docs/build.md` and `docs/release.md`.

Goal: make catoastro, a GPL-3.0-or-later macOS (Apple Silicon) astronomy application
derived from SkyChart 4.3-5054, publishable without the license blockers in
`docs/licenses.md`, by the workstreams W0–W14 in the plan.

Rules that override convenience:

* Follow the plan's operating rules and clean-room protocol exactly. Never let an
  implementer see the encumbered source of the component it rewrites.
* Tests or recorded test vectors before every change; never weaken a gate.
* Work task by task on `ws/<task-id>-<slug>` branches with pull requests; small focused
  commits; no agent attribution in commit messages; never commit secrets, `.env*`,
  certificates, build output, `CLAUDE.md` or `.claude/`.
* Stop and ask the owner for anything marked **OWNER**, any new license interpretation,
  and any feature removal not already listed in the plan.
* Signing, notarization, publishing, and the manual native-test questions are owner
  actions. You may run `build.sh`, `test.sh --native --automated-only`, and all CI.

Start with Phase 0. If `pu-shd/catoastro` does not exist yet (owner action O1), stop after
preparing T0.2 locally and report. Report progress per task: what changed, evidence (CI
links, VM build log excerpts, link-map checks, test counts), and what is blocked on the
owner.
