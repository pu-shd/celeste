# Cartes retirement handoff — 2026-11-12

The owner authorized migrating the old Cartes issues and evidence, then
deleting that repository. Private `pu-shd/celeste` remains the sole active
repository: application source on `main`, packaging on `packaging`.

The [complete migration index](../evidence/cartes/README.md) resolves every
original issue, PR, comment, workflow run, artifact and branch reference.
[Archive issue #61](https://github.com/pu-shd/celeste-archive/issues/61) contains the durable private
snapshot and the actual final deletion/API and CI receipts. Deletion is gated
on verified preservation and successful source and packaging CI.

## Preserved records

- All 58 native issues transferred, with all seven original open tasks still
  open. Author, creation date, body, discussion, labels, state and milestone
  checks accompany the migration. GitHub assigns new issue and comment IDs;
  the map records the actual destinations.
- All 89 closed PRs are recreated as clearly labeled closed archival issues,
  with original descriptions, comment/review transcripts, outcomes and commit
  identities. These records do not claim new merges or checks.
- All 245 workflow runs and 247 available execution log archives, including
  the two earlier attempts, are preserved with original outcomes and job/step
  metadata. All 23 artifact ZIPs match their original GitHub SHA256 digests.
- All 78 original branch tips and 288 referenced commits remain reachable in
  Celeste history. Frozen file links use original commit IDs. Three file
  paths renamed during rebranding resolve to verified historical commits.
- No releases or initialized wiki existed in Cartes; discussions were disabled.

The main snapshot is `9407786eacacae9a7dba578ef6dfbe44af8092cb065f17a3916b7b172629f20a` (SHA256),
2700800 bytes, with 2014 members. Additional checksummed
snapshots preserve earlier attempts, transferred timelines and original
Celeste discussions before link edits. Restore commands, file hashes and
inventory details are in the index. Build output and raw API dumps stay out of
Git commits; the snapshot lives in private issue comments and is read back and
verified byte for byte. Nothing fetched or restored is executed.

## Current open issues

| Previous Cartes issue | Celeste issue | Remaining work |
| --- | --- | --- |
| 49 | [#109](https://github.com/pu-shd/celeste-archive/issues/109) | Rights review: 469 REUSE exceptions, 20 ScanCode findings, 109 data records; counts overlap. |
| 47 | [#107](https://github.com/pu-shd/celeste-archive/issues/107) | Attach the validated SBOM to an authorized release; no release exists. |
| 50 | [#110](https://github.com/pu-shd/celeste-archive/issues/110) | Owner release stages. |
| 51 | [#111](https://github.com/pu-shd/celeste-archive/issues/111) | Release acceptance umbrella. |
| 14 | [#74](https://github.com/pu-shd/celeste-archive/issues/74) | Optional clean-room H-transform decompressor. |
| 23 | [#83](https://github.com/pu-shd/celeste-archive/issues/83) | Optional migration from libsql to FPC sqldb. |
| 25 | [#85](https://github.com/pu-shd/celeste-archive/issues/85) | Fallback clean-room INDI client from its protocol specification. |

Original task descriptions and scope remain authoritative; the migration
does not complete optional work or approve any additional redistribution rights.

## Source and packaging validation

Source [PR209](https://github.com/pu-shd/celeste-archive/pull/209) moves live ScanCode
and documentation tracking links. New tests preserve approved clean-room and
hash-pinned supporting evidence byte for byte, require live tracking fields to
use Celeste, and retain all unresolved rights counts. Local source suite:
498 tests, zero skipped. Its four gates include ARM64 Linux compilation,
REUSE/data/footprint checks, ScanCode and dependency validation. Exact review CI:
[43224644353](https://github.com/pu-shd/celeste-archive/actions/runs/43224644353).
Source merge: `686b1048d231023293411150e765253ef7219dcc`; integration CI
[43228794370](https://github.com/pu-shd/celeste-archive/actions/runs/43228794370).
Final accepted source and packaging outcomes are recorded on archive issue #61.

Packaging adds the tested mapping, binary evidence restoration helper,
native-transfer normalization and fail-closed retirement gate. Local packaging
suite: 735 tests, zero skipped, with lint/types/schema checks passing. Regressions
cover chunk completeness/corruption, correct old branch and issue namespaces,
frozen-path overrides, preservation of original code/reference context,
historical closing directives and exact inventory/CI prerequisites. GitHub can
rewrite a transferred issue number while retaining an old comment ID; the
resolver canonicalizes both old-repository and already-Celeste comment
links through the verified map. Original PR descriptions are compared using
only captured reference substitutions; other text changes fail the audit. Current
editable documentation and issue/PR references use the migrated destinations.
Signed or frozen historical text keeps its original bytes and resolves through
the mapping rather than being rehashed or falsely relabeled.

No application implementation, installed data, build recipe, approval state or
license allowlist changes. The live lock advances to reviewed source
`686b1048d231023293411150e765253ef7219dcc`, because the input gate correctly
rejects a stale pin after `main` advances. The gate was not bypassed. The
previously tested candidate retains source
`f7f41543fa96ce95d0ac373141f5afc4d804072a` in its recorded snapshot. Existing VM/native candidate evidence
remains associated with its original snapshots; this metadata maintenance does
not relabel an old candidate as a new build. No signing, notarization,
verification, publication or release creation ran.

## Retirement and operator steps

The target is still private and independent, with no parent-fork relationship
to Cartes. The existing credential already has deletion scope. No secret,
token, key or permission was added. Delete only the exact recorded source
repository after all inventories, readbacks, Git reachability, current links
and source/packaging gates pass. Record the authenticated 404 after deletion
and confirm Celeste still exists with both branches.

The obsolete local `cartes-history` remote and its historical branch upstream
settings can then be removed. Local branches and commit histories remain.
For explicit local overrides, use `CARTES_GITHUB_REPO=pu-shd/celeste`;
this run did not read or edit `.env`. Continue work on `packaging` tracking
`origin/packaging`; application source
is `origin/main`. Historical local `main`/`celeste` branches retain their
original tips and are not repointed to different histories.

Use the new issue numbers above for future work. For historical references,
consult the map and archive rather than recreating the old repository or
inventing successful checks. Rights review and the owner-controlled release
tasks remain open. Repository retirement does not authorize a release.
