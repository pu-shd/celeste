<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 Celeste contributors -->
# License removals in Git history

The Celeste `1.0.0-rc.9` source and installer use the reviewed files listed in
the [rights ledger](rights-review-ledger.md). That review covers the release
trees. A public Git repository also distributes files from earlier commits
that remain reachable through branches, tags and pull requests.

## Removal and provenance

Celeste is based on [SkyChart 4.3-5065](https://github.com/pchev/skychart/tree/9679815d1063e55902353d682d431e5cdd36376c)
by Patrick Chevalley and contributors. The [rights ledger](rights-review-ledger.json)
records retired files and original SHA-256 digests. The
[upstream change record](../../config/upstream-merges.json) records prior Git
blob IDs, the relevant issue and an evidence note for each reviewed change.

The history review also includes earlier removals from the fork. The original
sources and reasons are in the records for [DSS CD-ROM extraction](online-dss.md),
[plan404](plan404-removal.md), the [XML parser](fcl-xml-port.md), [record sorting](mrecsort.md),
[numeric controls](enhedits.md), [variable-star samples](variable-data.md) and
[constellation figures](constellation-figures.md). The records for
[CheckLst](checklst.md), [polynomial fitting](poly.md),
[Earth maps](earthmaps.md) and [planet textures](planet-textures.md) describe
replacements that reuse an existing path.

The rewrite removed the historical copies at 647 retired paths and
6,774 identified Git objects. The object check covers copies at other paths
and reviewed replacements whose current files use the same name. The
current source and packaging trees and both original `rc.9` trees had the
same tree IDs before and after filtering. The corresponding-source archive
still records the original build commits.

## GitHub publication

The public repository starts from the rewritten history. The
[private archive](https://github.com/pu-shd/celeste-archive) holds the original
pull requests, CI runs and references. Issue and PR numbers in pre-cutover
provenance refer to that archive.

The [history inventory](public-history-inventory.json) records the retired
paths, original Git blob IDs, any aliases, and the evidence behind each
removal. Run `python3 -m tools.compliance.public_history` after fetching
Celeste's refs and before pushing changes. The source compliance job runs
the same check. Use a separate review clone for original SkyChart commits.
[Upstream integration and contributions](https://github.com/pu-shd/celeste/blob/packaging/docs/upstream-merge.md)
