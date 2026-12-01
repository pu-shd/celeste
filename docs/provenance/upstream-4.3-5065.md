<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Upstream 4.3-5065 merge (includes 4.3-5059)

Tracking issues: [#213](https://github.com/pu-shd/celeste-archive/issues/213)
(4.3-5059) and [#214](https://github.com/pu-shd/celeste-archive/issues/214)
(4.3-5065). One whole-tag merge of 4.3-5065 covers both, because 4.3-5059 is
its ancestor.

| Tag | Annotated tag object | Peeled commit |
| --- | --- | --- |
| `upstream/4.3-5059` | `c56af9a5da7d8fbd24938f5564d8870e26e47f11` | `a56ee18a2f4505709a71bebe859d220699d77750` |
| `upstream/4.3-5065` | `9d7bc09ac4a8d9514fac446c5267aeaf6d357584` | `9679815d1063e55902353d682d431e5cdd36376c` |

Both tags were fetched from `https://github.com/pchev/skychart.git` and mirrored
unchanged. Their peeled commits match the detector notices. The previous base
`upstream/4.3-5056` (`96b9810c`) is an ancestor of both. There are nine upstream
commits after that base and no cherry-picks.

## Incoming delta

`git diff --name-status --no-renames upstream/4.3-5056 upstream/4.3-5065`
lists 12 modified paths. No paths are added, deleted or renamed, and no data
files change:

```
M	skychart/component/indiclient/pu_indigui.pas
M	skychart/fu_chart.pas
M	skychart/fu_config_catalog.pas
M	skychart/fu_config_system.lfm
M	skychart/fu_config_system.pas
M	skychart/pu_detail.pas
M	skychart/pu_imglist.pas
M	skychart/pu_main.pas
M	skychart/pu_mount.lfm
M	skychart/pu_mount.pas
M	skychart/pu_search.pas
M	skychart/u_constant.pas
```

The detector flagged no replaced-code or data paths. So the owner-approval gate
does not apply and the clean-room boundary is not touched. The security flags
cover `pu_search.pas` and `u_constant.pas`. The rebrand flags cover
`pu_main.pas` and `u_constant.pas`.

Behavior changes:

- INDI: the INDI panel opens at the chart level and follows server changes. The
  title bar shows `server:port`. The telescope connection cannot change while
  connected.
- Detail search: Simbad and Vizier name lookups, and Simbad coordinate lookups,
  use the Sesame mirror chosen in General setup (CDS, CfA Harvard or IDIA). All
  mirror URLs are HTTPS. The HyperLeda `http://` links and the NED and SGA
  links are unchanged from 4.3-5056. `infoname_url` and `infocoord_url` now
  have the name in column 1 and the mirror URLs in columns 2 to 4. Every
  reference in the merged tree uses the new layout.
- SAMP: local file URLs use forward slashes, keep Windows drive letters and
  encode spaces as `%20`.
- User objects activate when loaded, and there is a Lazarus 5.0 fix.

No delta line adds or removes license, copyright, SPDX or warranty text.

## Conflict resolution

There is one conflict, in the `uses` clause of `skychart/fu_chart.pas`. The fork
removed `u_grappavar` ([grappa-retirement.md](grappa-retirement.md)), and
upstream adds `pu_indigui`. The resolution keeps the retirement and adds
`pu_indigui`. The delta reintroduces no retired component, encumbered unit or
removed data. The branding footprint report from `main` was read before the
merge. No branding allowlist or footprint baseline changes.

## Licensing review

The incoming tag tree was exported read-only and scanned with the fork's
trusted `tests` and `scanner` images, with networking off and no credentials:

- REUSE `lint --json` exit status 1 (findings): 3454 files, 3104 without
  copyright and 3292 without licensing metadata. This matches the
  pre-REUSE state of raw upstream. The fork's merged-tree REUSE gate covers the
  12 delta paths.
- ScanCode exit status 0, 3459 files, no scan errors. Delta detections:
  `pu_indigui.pas` GPL-3.0-or-later. `fu_config_system.pas` reads as
  GPL-2.0-only, which is its truncated notice covered by owner decision O4
  ([indi-or-later.md](indi-or-later.md)). The other `.pas` files read as
  GPL-2.0-or-later. `pu_imglist.pas` and both `.lfm` files have no detection,
  the same as before.

Merged-tree follow-ups:

- `fu_config_system.lfm` and `pu_mount.lfm` now differ from the original
  imported blobs. Each gets a `.license` companion with its original REUSE
  metadata and the dated modification notice. The serialized bytes are
  preserved.
- `pu_indigui.pas` code changed and its GPL-3 notice is byte-identical. The O4
  gate pins that notice (PR #215, owner decision of 2026-11-30). The historical
  full-file hash is not rebaselined.
- The edits-probe UI registry (`tests/edits/ui-manifest.json`) is regenerated
  for the two changed forms: `f_config_system` (89 to 91 components, the new
  mirror selector) and `pop_scope` (92 to 94). The probe inputs do not change.

## Footprint record

`config/upstream-merges.json` records this merge for the footprint gate. For
each of the 12 delta paths it lists the fork blob before the merge (parent 1 of
the merge commit), the merged fork blob, and the upstream blobs at
`upstream/4.3-5056` and `upstream/4.3-5065`. All were read from local Git
objects, not from a remote response. The gate runs its existing branding,
#117 feature and translation checks on the pre-merge identities. The frozen
4.3-5056 prebrand baseline and `CHANGES.md` stay unchanged. This document is
the merge's change record.
