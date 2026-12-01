# Repository consolidation and private CI access

This is the record of the original private repository, now at
[pu-shd/celeste-archive](https://github.com/pu-shd/celeste-archive). The public
repository uses [scrubbed Git history](https://github.com/pu-shd/celeste/blob/main/docs/provenance/public-history-review.md).

On 2026-11-11 the owner authorized consolidating the source and packaging
histories into private `pu-shd/celeste`, preserving their separate layouts.
Application source stays on `main`; packaging lives on `packaging`. Neither
repository is made public. Existing Cartes issue, PR and CI URLs remain valid.

`repository-consolidation.json` records the exact old branch tips and the
preservation-only packaging history anchor. Its first parent is the accepted
Cartes integration commit; additional parents retain every otherwise-unreachable
branch history. The anchor tree is byte-identical to that accepted packaging
tree. Original source, packaging and upstream commit IDs are not rewritten.
All 78 recorded Cartes branch tips are ancestors of the new packaging history.

## Authentication and checks

The packaging input-validation step supplies only its automatically generated,
job-scoped `GITHUB_TOKEN`. Git receives an environment-only Authorization header
scoped to the canonical HTTPS URL of `GITHUB_REPOSITORY`. Invalid repository,
server or token context fails before Git runs. The token never appears in argv,
Git config files, archives or build guest environments. Public third-party Git
sources receive no matching authorization header. CI remains `contents: read`.

Operator source fetches use their existing SSH agent via a process-local HTTPS
to GitHub SSH transport rewrite. SSH private files, Keychain, user SSH config,
agent forwarding and arbitrary environment overrides remain disabled. No new
secret, PAT, key, repository visibility change or permission expansion is needed.

Source PRs target `main` and retain all four source gates. Packaging PRs target
`packaging` and retain lint/types/tests and exact pinned-input verification.
Non-provisional packaging membership is checked against `origin/packaging`,
never application `main`. Source and packaging snapshots stay independently
pinned and are included in corresponding-source archives.

The default-branch upstream workflow checks out `packaging` and uses only the
default token with contents read and issues write. Detection remains weekly and
manual, issue-only, and never merges upstream. The default-branch manual
release-evidence workflow also checks out reviewed `packaging`. Packaging PR
release-record validation still checks its PR content, rather than substituting
a different branch. No release stages run during consolidation.

## Cutover order

1. Preserve both histories and validate new code with failing-first tests.
2. Pass all source and packaging CI gates in Celeste, full isolated VM build
   and automated native acceptance; manually dispatch the migrated detector.
3. Delete the old source deploy key and Cartes Actions secret only after new
   same-repository CI is green. Re-run packaging CI after deletion.
4. Disable superseded Cartes workflows so the old weekly detector cannot open
   duplicate notices. Keep the old repository and its historical evidence.

The final acceptance evidence records exact commits, runs and credential
retirement checks. Signing, notarization, final verification, publication,
release creation and unresolved licensing decisions remain separate owner work.

See the [completed consolidation handoff](../plans/repository-consolidation-handoff.md)
for the accepted commits, execution receipts and remaining blockers.
