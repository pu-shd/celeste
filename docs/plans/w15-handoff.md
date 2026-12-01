# W15 upstream tracking handoff

W15/#120 makes upstream tracking issue-only and records a repeatable whole-tag
merge procedure. The implementation is deployed on packaging default branch
`celeste`. No newer upstream release was merged during W15.

## Detector and evidence

The workflow runs Mondays at 06:17 UTC and by manual dispatch. Its only token is
the default `GITHUB_TOKEN`, with `contents: read` and `issues: write`. No PAT,
new secret, repository permission, contents write or PR write was introduced.
It checks every newer numeric release tag, verifies the current base and fetched
commits, reads changelog/numstat in an empty bare repository, and creates or
updates one issue per tag, including closed notices. It never checks out or
executes upstream code, creates a PR, changes a lock or merges anything.

The one rules file, `config/upstream-tracking.json`, covers replaced/removed
components, retired xhip/Hipparcos/Tycho defaults, shipped data, networking/TLS,
file parsing and the exact 17 rebrand paths. Notices contain the tag, current-base
commit range, complete changelog, diffstat, path flags and suggested triage.
Upstream messages/filenames are escaped, including HTML, Markdown and mentions.
Failed APIs, malformed output, missing/moved tags, changed reported commits,
non-ancestor histories, duplicate notices and oversized bodies fail visibly.
A new tag on the unchanged base commit still receives an explicit empty-delta
notice. Runs are serialized and issue listing is paginated.

| Evidence | Link / result |
| --- | --- |
| Detector, rules and merge docs | [Packaging PR #145](https://github.com/pu-shd/celeste-archive/issues/206), merged as `c9d3307052845a643c6c07d97635d1aaf642435e` |
| Successful deployed manual dispatch | [Run 42857174769](https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42857174769): base 4.3-5056, `update: false`, `notices: []` |
| Fixture-test CI and verified pin | [Run 42856453605](https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42856453605): both jobs pass, including all 43 detector vectors |
| Persisted container evidence | [Run 42872464465](https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42872464465): downloaded JUnit proves 675 tests, zero failures/errors/skips; both golden files match the reviewed fixture |
| Evidence export and handoff | [Packaging PR #146](https://github.com/pu-shd/celeste-archive/issues/207); requires green CI before merge |
| Packaging post-merge CI | [Run 42857172964](https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/runs.md#run-42857172964): both jobs pass on rerun |
| Footprint report implementation | [Fork PR #53](https://github.com/pu-shd/celeste-archive/pull/53), merged as `d12ea84855fb50cc1f5f8a1c23c30b0f79a92c75` |
| Fork PR CI | [Run 42848492760](https://github.com/pu-shd/celeste-archive/actions/runs/42848492760): all four gates pass |
| Fork post-merge CI | [Run 42854651720](https://github.com/pu-shd/celeste-archive/actions/runs/42854651720): all four gates pass |

The recorded 4.3-5054→4.3-5056 fixture contains exactly two commit messages and
two changed files: `pu_search.pas` (30 additions/14 removals) and `u_constant.pas`
(4/3). Both are flagged for networking/security; `u_constant.pas` also intersects
the rebrand allowlist. No replaced-code or shipped-data path changed. Its golden
body is `tests/data/upstream/5054-5056.md`. An actual metadata-only bare fetch
matched the recorded JSON exactly. Offline replay reaches the issue creation
boundary and compares the full golden body without any network access.

No tag newer than **4.3-5056** was found. **No upstream tracking issue was opened**
and no new upstream merge is pending from this run. The deployed status artifact
was downloaded and inspected, rather than inferred from an empty log.

## Changes and validation

New detector tests cover the golden delta, all relevance categories, exact
rebrand paths, escaping, multiple newer tags, no-new-tag/no API calls,
paginated existing/closed-issue updates, duplicate prevention, moved tags,
fetch-time movement, ancestry/parse failures, body size, and visible CLI/API
read/create/update failure. Two Docker mock cases also require fresh exported
JUnit and reject missing or stale reports after a successful container exit.

The complete local packaging suite passes **675 tests, zero skips**, plus
shellcheck, ruff lint/format, mypy and schemas. Fork compliance passes **463
tests, zero skips**, plus lint/types, REUSE, provenance and footprint gates.
The same suites ship in pinned Docker images and run via `docker-compose` in CI.
Packaging CI now mounts only `build/test-results`, clears stale JUnit before
each container run, requires a nonempty exported report, and publishes it with
the reviewed golden fixture. The in-container gate still validates positive
test counts and zero failures/errors/skips; no gate was weakened.

The existing fork footprint check now emits human-readable
`build/branding-footprint.md` alongside JSON, both published in the
`compliance-evidence` artifact. The downloaded CI artifact reports PASS:
17 branding paths with reasons, 72 separately pinned scientific-feature paths
with issue/provenance, 472 total modified upstream files and 299 retired files.
Categories overlap. Earlier remediation points to CHANGES/provenance; the
original allowlists, hashes, frozen notices and PO integrity checks remain.

The packaging lock advances only to the accepted fork tooling merge `d12ea848`;
`upstream_version` and `based_on` remain **4.3-5056 / 96b9810c**. This is required
by the unchanged gate that verifies the fork-main ref against its pin. The fork
delta contains only CI, reporting, tests and documentation, with no application
or data changes. The fresh W15 provisional fetch/full VM build and mandatory
automated native gate use packaging snapshot
`31535f0eb4786deafebf015a71d1477f93aa3846` and that exact source pin.

The fresh normal fetch, full VM build and automated native command all exited
0. All seven mandatory native checks pass: launch, no crash report, explicit
upstream-profile import, free-default rendering, optional original-source
catalog, free-default records/HR references and pinned HTTPS. All 46 ARM64 maps
pass with no forbidden units/files or parsing errors. The SBOM gate reports
1318 files/13 packages and the legal gate retains all 34 texture credits.
Manual checks were not run; the `tested` stage remains incomplete by design.

Fresh regression output is isolated under
`work/catoastro-execution/w15/` (ignored):

- `fetch.log`, `build.log`, `native.log`: command results.
- `sign/1.0.0-rc.5/arm64/logs/build.log`: complete VM build output.
- `sign/1.0.0-rc.5/arm64/reports/native-candidate.json`: all mandatory automated
  native checks must pass; manual testing remains outside W15.
- `sign/1.0.0-rc.5/arm64/reports/linkmaps.json`: mandatory ARM64/forbidden-unit gate.
- `detector-deployed/result.json` and `fork-compliance/branding-footprint.*`:
  downloaded detector and footprint CI evidence.

The owner's original rc.5 output under `/Users/bino/cartes-work/sign/` is
preserved. The isolated test tree references only the retained byte-pinned c2
application baseline for the generated upstream-profile test, never a host user
profile. Golden and clean VMs are retained; only throwaway build clones may be
removed. No signing, notarization, final verification, publishing, release
creation, signing-key/Keychain access or third-party messaging occurred.

Both stale de-authorized files were deleted without reading their contents:
`work/catoastro-execution/catoastro-ci-readonly` and its `.pub`.

## Procedure, limits and next owner steps

[docs/upstream-merge.md](../upstream-merge.md) is the operational procedure. The
[plan](celeste.md) links it in W15 and records the clean-room operating rule:
never port changes to recordsort/mrecsort, catoedits/enhedits or CheckLst by
reading upstream's code. A relevant behavior change requires a new spec and
separate review/implementation processes, as in T5/T6/T8.4. Incoming-delta
REUSE/ScanCode scans, SPDX metadata and new-data provenance are required on
every merge; ambiguous rights go into `license_review`, never an unjustified
allowlist. The procedure links the accepted [Cartes #92](https://github.com/pu-shd/celeste-archive/issues/113)/4.3-5056 whole-tag merge, fork
and packaging gates, failed c1 and successful full c2 VM/native exercise.

[The upstream message](celeste-upstream-message.md) stays an unsent owner
draft, with original fixes worth offering and an explicit distinction from
upstream's own 5056 fixes. The owner sends any message.

For the next upstream release:

1. Dispatch `upstream-check.yml` on `pu-shd/cartes:celeste` with `gh workflow
   run` through `cartes.runner.SubprocessRunner` argv, or read the Monday notice.
2. Record triage in an issue comment (the detector refreshes the body): promptly review bug/security fixes, assess feature
   relevance, and obtain owner approval for replaced-code or data changes.
3. Verify the tag/commit, mirror `upstream/<tag>` in the fork and merge the whole
   tag on a topic branch. No cherry-picks; record reasons for separate reverts.
   Inspect the footprint artifact before conflicts and enforce clean-room
   separation before implementing any relevant replacement behavior.
4. Scan the incoming delta and proposed tree using trusted pinned tooling.
   Resolve new metadata/provenance and rights findings explicitly. Require all
   four fork CI jobs, forbidden-unit maps and Linux compilation; monitor each run.
   Merge the fork-main PR only when gates pass.
5. Open a packaging pin PR into `celeste` for the actual fork merge. Update
   source commit, upstream_version/based_on, and any deliberate product version
   through the canonical identity unit. Update the explicit pin/base regression
   to the reviewed identities. Run local and container CI; merge green.
6. Run normal provisional fetch, full VM build and automated native tests for
   the exact pin/version. Retain commits, logs, native JSON, maps and workflow
   URLs in the issue. A failed or skipped result is not acceptance.
7. Close the tracking issue with that evidence; update progress and the unsent
   contribution draft. Release stages remain separate owner work.

W15 functional acceptance is bounded to detection, reports and this maintenance
procedure. Unrelated rights reviews and owner release/manual tasks remain out
of scope. Retained failures: two intermediate CI runs correctly rejected the
old pin after fork main advanced; updating to the reviewed tooling commit fixed
them. A cancelled packaging post-merge run passed on rerun. One local run hit
the pre-existing source-archive gzip timestamp reproducibility flake; subsequent
unchanged full runs passed. No archive code or test was relaxed for W15.
