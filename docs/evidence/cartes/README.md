# Cartes tracking and evidence migration

The owner authorized migrating the old Cartes records to private Celeste
and deleting the old repository. Application source remains on `main`;
packaging remains on `packaging`. No repository was created or renamed.

| Preserved records | Count | Index |
| --- | ---: | --- |
| Native issues, including seven still open | 58 | [Issues](issues.md) |
| Closed PRs, recreated as closed archival issues | 89 | [PR records](pulls.md) |
| Workflow runs, including original failed/cancelled outcomes | 245 | [Runs and job/step results](runs.md) |
| Available workflow execution log archives, including earlier attempts | 247 | [Snapshot](#restore-the-evidence) |
| Retained artifact ZIPs, original digest verified | 23 | [Artifacts](artifacts.md) |
| Original branch tips | 78 | [Frozen branch identities](branches.md) |
| Unique branch/PR/run commits, all in Celeste ancestry | 288 | [Preservation](#git-and-historical-identities) |

No releases or initialized wiki existed in Cartes. Discussions were disabled.
The target remains private and is an independent repository, so deleting Cartes
does not delete a private fork. Existing credentials already permit deletion;
no secret, key, token or permission was added.

The [machine-readable map](../../../config/cartes-retirement-map.json) resolves
old issue, PR, comment, run, artifact and branch references. Native transfer
changes GitHub issue/comment IDs; original authors, creation dates, discussions,
state and labels were checked, and milestone associations are retained.

## Current open work

| Original Cartes issue | Current Celeste issue | Scope |
| --- | --- | --- |
| 14 | [#74](https://github.com/pu-shd/celeste-archive/issues/74) | T3.2: Optional clean-room H-transform decompressor |
| 23 | [#83](https://github.com/pu-shd/celeste-archive/issues/83) | T7.2: Optional migration from libsql to FPC sqldb |
| 25 | [#85](https://github.com/pu-shd/celeste-archive/issues/85) | T8.2: Fallback: clean-room INDI client from the protocol specification |
| 47 | [#107](https://github.com/pu-shd/celeste-archive/issues/107) | T13.2: SBOM per release |
| 49 | [#109](https://github.com/pu-shd/celeste-archive/issues/109) | T13.4: Close every license review item |
| 50 | [#110](https://github.com/pu-shd/celeste-archive/issues/110) | T14.1: Celeste 1.0 release run |
| 51 | [#111](https://github.com/pu-shd/celeste-archive/issues/111) | Celeste 1.0 (working name catoastro): tracking |

Rights review remains open: 469 REUSE exceptions, 20 ScanCode findings and
109 installed-data records. Counts overlap. The live source pin advances to the reviewed tracking-only merge
`686b1048d231023293411150e765253ef7219dcc`; the existing candidate artifacts
and their recorded source pin remain unchanged. No license approval, signing,
notarization, verification, publication or release creation is part of retirement.

## Restore the evidence

The permanent private archive is [Celeste #61](https://github.com/pu-shd/celeste-archive/issues/61).
Its comments store numbered Base64 data chunks. The tested restoration helper
rejects missing, duplicate or corrupt chunks and verifies the complete SHA256
before writing a new output file. Nothing restored is executed.

From a checkout of the packaging branch with the project venv installed:

```text
.venv/bin/python -m cartes.retirement --issue 61 --sha256 9407786eacacae9a7dba578ef6dfbe44af8092cb065f17a3916b7b172629f20a --output work/cartes-evidence.tar.xz
```

Main snapshot: 2700800 bytes, 2014 members,
42,838,140 uncompressed bytes. `MANIFEST.json` records every member hash.
Original workflow log contents retain their exact bytes; ZIP containers were
repacked for storage. Artifact ZIPs retain their exact original bytes and all
23 match their original GitHub SHA256 digests. Raw API records, PR descriptions,
comments, reviews, inline locations, timelines and check/status metadata are
available in the snapshot; build output and raw dumps are not committed to Git.

Additional files use the same command with the corresponding SHA256 and output
filename. All were read back from Celeste and verified before retirement.

| Supplemental file | Bytes | SHA256 |
| --- | ---: | --- |
| `run-42857172964-attempt-1.zip` | 36874 | `7d7974fceeba2687cf730a7120ab5358b4f3a6310330089ffd24f556192a8bab` |
| `run-42596543842-attempt-1.zip` | 38147 | `567282fd65ff8266068f44141c234417d07eacbb6c99d88b4a50ad8fccb8503c` |
| `tracking-before-rewrite.tar.xz` | 135128 | `0c984c20bd0c8c1aa0de077071c2b4f3cf2c3b3973caff18e4e1e3a97fba1f88` |

The tracking supplement preserves transferred issue timelines, original
Celeste PR descriptions/comments before link edits, and old-to-new identities.
The complete local inventory and readback proofs are retained under
`work/cartes-retirement/` in the operator checkout.

## Git and historical identities

All 288 referenced commits are ancestors of Celeste's accepted packaging
history. Every old branch tip, PR base/head/merge commit and run head is retained.
Frozen file links use original commit IDs; old `main` links are not redirected
to the application's different `main` tree. Three renamed-file links resolve to
verified historical commits containing the original files.

Historical commits, source archives, candidate hashes, approved clean-room
specifications and hash-pinned grant evidence retain their original bytes.
Their old textual references can be resolved through this map. GitHub cannot
retain live PR objects or workflow runs across repository deletion: PRs are
clearly labeled archival issues, and original outcomes remain historical data.
The snapshot preserves the original records rather than fabricating new checks.

## Deletion gate and receipts

The retirement gate requires exact inventory coverage, verified archive
readback, preserved Git ancestry/wiki state, resolved current links, a private
independent target, no open source PRs and successful source and packaging CI.
Deletion is a separate final operation. Its actual API receipt and final CI
links are posted on the archive issue after both branches pass their gates.
Removing the old local remote preserves local branches and commits; historical
branches lose only their obsolete Cartes upstream settings.
