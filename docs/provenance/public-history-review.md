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

The local rewrite removed the historical copies at 647 retired paths and
6,483 identified Git objects. The object check covers copies at other paths
and reviewed replacements whose current files use the same name. The
current source and packaging trees and both original `rc.9` trees had the
same tree IDs before and after filtering. The corresponding-source archive
still records the original build commits.

## GitHub publication

The local trial does not change the hosted repository. At the time of review,
63 hosted pull-request refs had a retired WCSTools file in their head trees.
GitHub treats pull-request refs as read-only. Publish from a clean repository
that has no refs to the original history, and keep the hosted review history
private. Fetch original upstream tags into private staging for review.
[GitHub history removal guidance](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository)
