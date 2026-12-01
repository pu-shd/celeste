# Following SkyChart upstream

Celeste tracks release tags from [SkyChart](https://github.com/pchev/skychart).
Detection opens review issues in Celeste. Maintainers review and adapt approved
changes on Celeste branches. The owner sends any upstream messages.

## Detection and triage

`.github/workflows/upstream-check.yml` runs Mondays at 06:17 UTC and supports
manual dispatch on the default branch, `main`. Both check out `packaging`. It uses only the
default `GITHUB_TOKEN`: `contents: read` for checkout and `issues: write` for
notices. It has no PAT, additional secret, contents write or PR write permission.
The workflow serializes runs so concurrent detections cannot create duplicates.

`python -m cartes upstream-check --write --open-issue` checks every numeric
`major.minor-revision` tag newer than `upstream.lock.json`'s `based_on`. It verifies
the base tag's peeled commit. Each new tag gets one issue identified by its tag
marker. A subsequent run updates that issue, including a closed issue; closing
it records triage and does not authorize a merge. A reported tag that moves to
another commit fails for investigation, preserving the original notice. A newer
tag on the unchanged base commit still gets a notice with an empty delta.
The detector paginates all
issues rather than depending on the eventually consistent search index. It
recognizes #121's original markers. The detector owns and refreshes the generated
issue body; keep the marker intact and record owner triage/approval in comments,
which it never edits. Multiple matching issues fail for explicit
reconciliation rather than silently choosing one.

The detector fetches into an empty bare repository with no checkout or template
hooks, verifies both fetched tag commits and ancestry, and reads only commit
messages and NUL-delimited numstat. It never reads source bodies or executes
fetched material. Upstream text is escaped inside HTML pre elements, including
mentions, Markdown links and closing tags. Oversized issue bodies, missing or
moved bases, invalid output, non-ancestor histories and failed Git/GitHub commands
fail the run visibly. Nothing is truncated into a misleading success.

`config/upstream-tracking.json` is the single versioned relevance rule file.
It covers replaced/removed code and retired Hipparcos/Tycho/xhip defaults,
shipped data, networking/TLS and file parsing, and the exact 17 reviewed rebrand
paths. Path flags are conservative review hints; they do not replace reviewing
the incoming metadata and licensing. SOFA-derived projection/catalog routines
are flagged even though their filenames do not say SOFA. When the fork's
branding allowlist changes, review the exact-path rule and its 17-path fixture
together. Never expand a rule to justify restoring removed code or data.

The notice includes the current-base commit range, complete commit-message
changelog, per-file added/removed counts (binary files marked `-`), flags and
these suggestions:

- Bug or security fix: merge promptly after review and the required gates.
- Feature: assess macOS and Apple Silicon relevance and record the decision.
- Replaced code or data: obtain owner approval before merging.
- Rebrand path: anticipate conflicts; retain the canonical identity unit and
  translation overlays, original authorship and frozen notices.

The fixture `tests/data/upstream/5054-5056.json` records the actual metadata for
`b2e4038f70bdff0cf994846aea39dff2c05a03bc` through
`96b9810c6a5058fa32ee307c64f409e59752800c`. Its golden issue body is adjacent.
Tests replay the detector through the issue boundary offline, including update
instead of duplicate, no-new-tag, API failure and escaping cases. Run
`./scripts/test.sh --local` or `./scripts/test.sh --container` (`docker-compose`).
Container CI runs the same lint, format, type, schema and nonempty/no-skip suite.

## Owner steps for the next release

All external commands must go through `cartes.runner.SubprocessRunner` as argv
lists. The Git commands described here are argv operations, never interpolated
shell strings. Build upstream application code only in the macOS VM or an
ARM64 container. Do not expose credentials, directory shares or bridged
networking to build guests.

1. Read the detector issue. Record the bug/security/feature decision, flags,
   incoming commit identities and any required owner approval. Confirm the tag
   has not moved and that the base still matches the packaging lock. Do not
   merge a new release as part of a detection-only run.
2. Fetch the pinned base and incoming tags into a separate review clone of
   SkyChart. Verify the peeled commits and check that the base is an ancestor of
   the incoming tag. Review the full tagged delta in that clone.
   Create a topic branch from Celeste's `main`. Apply or adapt only the reviewed
   changes as new commits on that branch. For a selected patch, export the
   reviewed paths with `git diff --binary <base> <incoming> -- <paths>`. In
   Celeste, run `git apply --check --index <patch>` before applying it. Resolve
   conflicts by adapting the reviewed change and recording the differences.
   Keep the original SkyChart refs and objects in the review clone.
   Before pushing, run `python3 -m tools.compliance.public_history` in Celeste.
3. Before resolving implementation conflicts, inspect the footprint report
   described below and apply the clean-room boundary. Record every conflict
   resolution and rejected change. Preserve `cu_branding.pas`, original PO bytes
   with their overlays, frozen T12.6 notices/CHANGES and scientific oracles.
   The immutable footprint baseline is evidence, not a file to regenerate to
   make an unexpected edit pass. New legitimate changes need separately
   reviewed exact identities/reasons and appropriate tests.
4. Review licensing on the incoming delta as well as the merged tree. Inventory
   all added, modified, renamed and deleted paths against `based_on`; use
   `git diff --name-status --no-renames <base> <incoming>` and retain the result
   as merge evidence. Run REUSE and ScanCode in the pinned ARM64 containers on
   an isolated incoming-tag worktree and save the raw reports, then run the
   full policies on the proposed fork merge. Raw upstream policy failures are
   findings to resolve, never a reason to skip the merged-tree gate. Changed
   existing files must be rescanned, not covered by stale hash exceptions.
   New files need SPDX/REUSE metadata; new data needs its source, grant,
   checksum, transformations and installed-data provenance before shipping.
   Ambiguous findings go into `license_review` and the review record. Never
   add them to an allowlist without a specific documented justification.
   Existing unrelated rights blockers remain unapproved.

   Build the existing `tests` and `scanner` images with `docker-compose build`
   from the trusted fork tooling tree, never from the incoming snapshot. Mount
   the untouched incoming tree read-only at `/incoming` using `docker-compose
   run --rm --volume <absolute-incoming-tree>:/incoming:ro`. Override the service
   command: for `tests`, run `/work/.venv/bin/reuse --root /incoming lint --json`;
   for `scanner`, run `/work/.venv/bin/scancode --license --copyright --info
   --strip-root --processes 2 --json-pp /work/build/incoming-scancode.json
   /incoming`. Prepare writable scanner cache/temp directories under the mounted
   `build/` as the existing scan script does. Save raw REUSE output and its exit
   status (1 means findings, other nonzero statuses are tool failures); require
   ScanCode to exit 0 and parse its complete JSON, including scan errors. Map
   findings to the retained incoming-delta inventory, review any new data outside
   compiled directories too, and link the review in the PR. Keep networking off
   and credentials absent. Then run the normal trusted fork commands
   `scripts/test.sh --container`, `scripts/scan.sh --container` and
   `scripts/compile.sh --container` on the proposed merged tree. Raw reports
   never substitute for these policy-enforced gates.
5. Open the fork PR into `pu-shd/celeste:main`. Require all four fork CI jobs:
   `compliance` (REUSE, provenance, footprint, tests), `scancode`,
   `dependency-lock`, and `compile-linux`. Require the forbidden-unit link-map
   gate and retain the map evidence; Linux compiles cdc, varobs and catgen.
   Run `./scripts/test.sh --local` before pushing and the container suites in
   CI. Missing, skipped, unparsed or failing results fail closed. Monitor every
   initiated workflow and fix failures. Merge only when all fork gates pass.
6. Open a packaging pin PR into `pu-shd/celeste:packaging`. Update the source
   commit to the actual fork merge, `upstream_version` and the complete
   `based_on` URL/ref/peeled commit in `upstream.lock.json`. Keep the product
   version in the T12.7 canonical identity unit; use the current Celeste
   product-version scheme rather than replacing the fork with an upstream pin.
   If a product-version change is needed, review it in the fork and pin its
   actual accepted commit. Update the deliberate pin/base regression in
   `tests/test_upstream_tracking.py` to those reviewed identities; never generate
   expected pins automatically from a remote response. Run local checks and all
   packaging CI before merge.
7. For that exact pin and candidate version, run the normal `scripts/fetch.sh
   --version <version> --provisional`, `scripts/build.sh --version <version>`
   and `scripts/test.sh --native --version <version> --automated-only` through
   the runner. Require a full throwaway macOS VM build, every mandatory
   automated native check and all required ARM64 link maps. Retain exact source
   and packaging commits, build log, native JSON, map report and CI URLs in the
   issue. A failed candidate remains recorded; a retry never relaxes a gate.
8. Close the tracking issue only after that end-to-end evidence is accepted.
   Update the plan/progress and upstream-message draft with useful original
   fixes. Draft only; the owner sends it. This procedure authorizes no signing,
   notarization, final verification, publishing or release creation.

## Clean-room boundary on every merge

Upstream changes to code Celeste replaced clean-room are never ported by
reading upstream's code: `mrecsort` → `recordsort`, `enhedits` → `catoedits`,
and CheckLst / `upsi_checklst`. If a behavior change matters, create a new
behavioral specification and have it reviewed and implemented in separate
processes with no shared source context, as in T5/T6/T8.4. The implementer gets
only the reviewed specification, public references and a worktree without the
encumbered paths. Never paste source patches or source-derived pseudocode into
the detector issue, implementation prompt or spec. Metadata flags are enough
to route this work; pause that component's implementation until separation is
established. Keep the original implementations in the upstream review clone.

## Footprint evidence

In the fork, `python -m tools.compliance.branding_footprint` writes both
`build/branding-footprint.json` and `build/branding-footprint.md`. The existing
branding and nonbranding checks retain their exact gates. The Markdown report
lists all modified and retired upstream paths, distinguishes the 17 branding
paths from the 72 scientific-feature paths, and includes the allowlist reasons
and feature issue/evidence references. Earlier remediation is identified with
its CHANGES/provenance history. These categories can overlap for a file; counts
must not be added to infer total divergence. CI publishes both reports in the
fork's `compliance-evidence` artifact. Read it before conflict resolution and
retain the report with the incoming-delta inventory for each merge.

The frozen prebrand baseline is from the 4.3-5056 merge. Each later reviewed
integration adds one record to the fork's `config/upstream-merges.json`, in
increasing tag order. A record names the original upstream tag, peeled commit, tracking
issues and provenance document. For each changed path it lists the fork blob
before and after the integration, and the upstream blobs at the
previous and new tags. Read upstream identities from the isolated review clone and Celeste identities
from the topic branch and its base. The gate requires the current file to equal the latest
`after` and runs every existing branding, feature and translation check on the
pre-merge identity. So a record can't cover a fork edit that wasn't reviewed,
and upstream's own blob must have changed. The first record is
[4.3-5065](https://github.com/pu-shd/celeste-archive/pull/218).

Some edits outside the delta paths also change for a merge: `.license`
companions for changed serialized files, the edits-probe UI registry for
changed forms, and an owner-approved notice-byte pin when frozen license
evidence gets ordinary code changes ([PR #215](https://github.com/pu-shd/celeste-archive/pull/215)).
Review each one in a reviewed PR. Never rebaseline a frozen baseline or notice
file instead.

## Contributing fixes back to SkyChart

Use a separate clone of a GitHub fork of `pchev/skychart` for upstream PRs.
Add `https://github.com/pchev/skychart.git` as its `upstream` remote and
base the contribution branch on current `upstream/master`. In Celeste,
select the original fix and export only the relevant paths with
`git format-patch -1 --stdout <fix-commit> -- <paths>`. Apply the selected
patch in the contribution clone with `git am <patch>`, or implement the
equivalent fix there if the patch depends on Celeste changes. Preserve
authorship and applicable notices, run SkyChart's relevant tests, and review
the resulting diff against `upstream/master`. Push the contribution branch to
the SkyChart fork when the owner approves the submission. Use that branch as
the head of a PR to `pchev/skychart:master`.

Keep the contribution clone separate from the public Celeste checkout. Celeste
records the SkyChart base in `upstream.lock.json`. The public repository
[history record](https://github.com/pu-shd/celeste/blob/main/docs/provenance/public-history-review.md)
identifies retired paths and object IDs to exclude from future imports.
[GitHub fork-based pull requests](https://docs.github.com/en/pull-requests/how-tos/create-pull-requests/creating-a-pull-request-from-a-fork)

## End-to-end exercise: [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113) / upstream 4.3-5056

[#92](https://github.com/pu-shd/celeste-archive/issues/113) records the complete exercise
before rebranding. The mirrored
[upstream/4.3-5056](https://github.com/pu-shd/celeste-archive/tree/upstream/4.3-5056)
peels to `96b9810c6a5058fa32ee307c64f409e59752800c`; the full two-commit delta
changes only Sesame mirror requests and the Celestrak URL. No new files/data,
removed-component or clean-room changes needed an exception. Incoming-delta
review is retained in the fork's
[merge provenance](https://github.com/pu-shd/celeste-archive/blob/307eb96dd4224264472e0098bdce9d66f0500dfc/docs/provenance/upstream-4.3-5056.md).

[Fork PR #40](https://github.com/pu-shd/celeste-archive/pull/40) merged the whole tag
as `307eb96dd4224264472e0098bdce9d66f0500dfc` after
[all four fork gates](https://github.com/pu-shd/celeste-archive/actions/runs/42701056962).
Native URL vectors recorded 13 baseline failures, then passed all 25 checks.
[Packaging PR #121](https://github.com/pu-shd/celeste-archive/issues/183) pinned the actual
fork merge and updated upstream/based_on after
[packaging CI](https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42704790715).

The first normal candidate c1 failed the unchanged HTTPS gate. The accepted
normal c2 fetch/full VM build/automated-native run used packaging
`a8e6dbbd2958be5e89616ba390209d604acc042c`. The
[#92 acceptance comment](https://github.com/pu-shd/celeste-archive/issues/113#issuecomment-6824178317)
includes the retained local report paths.
It records 31 ARM64 maps, all 11 required outputs, no forbidden units/files or
parse errors, 25 URL checks, 4477 OpenSSL checks, 37 renderer previews and the
complete data/source/legal inventories. The 186 then-pending data rights were
not approved. W15 adds the reusable detector, report and procedure around this
already completed exercise; it does not claim that the later Markdown report
or weekly deployment existed during [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113). No new upstream merge is needed to
replay the exercise.
