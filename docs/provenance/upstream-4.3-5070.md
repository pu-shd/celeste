<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Upstream 4.3-5070 merge

Tracking issue: [#80](https://github.com/pu-shd/celeste/issues/80).

| Tag | Annotated tag object | Peeled commit |
| --- | --- | --- |
| `4.3-5070` | `946182ad10518cf0e386601f5a5d9e465b3aebc5` | `ee96601a4f651443318f01954823df1fa5a14ece` |

The tags `4.3-5065` and `4.3-5070` were fetched from
`https://github.com/pchev/skychart.git`. Their peeled commits match the
detector notice in #80. The previous base `4.3-5065` (`9679815d`) is the
parent range's start, and there are five upstream commits after it:

```
ee96601a More fix for Lazarus 2.2
b5acfb77 Fix for Lazarus 2.2
19d2ac79 Follow default color setting
1630c398 Update release notes
09eb78a4 Allow to load multiple observation list and show them with different color
```

This repository does not carry upstream history, so the delta was applied as
a three-way merge per file: the fork's file, the file at `4.3-5065` as the
base, and the file at `4.3-5070`.

## Incoming delta

`git diff --name-status --no-renames 4.3-5065 4.3-5070`:

```
M	skychart/cdc.lpi
M	skychart/cdc.lpr
M	skychart/cdc_version.inc
M	skychart/cu_plot.pas
M	skychart/cu_skychart.pas
M	skychart/fu_chart.pas
A	skychart/fu_obslist.lfm
A	skychart/fu_obslist.pas
M	skychart/pu_info.pas
M	skychart/pu_main.pas
M	skychart/pu_obslist.lfm
M	skychart/pu_obslist.pas
M	skychart/u_constant.pas
M	tools/doc/releasenotes.txt
M	tools/doc/releasenotes_fr.txt
```

The fork retired `tools/doc/releasenotes.txt` and
`tools/doc/releasenotes_fr.txt`, so their one-line additions are not taken.
`fu_obslist.lfm` and `fu_obslist.pas` are new upstream files, added
unchanged. No data file changes, and no path is renamed or deleted.

Behavior changes:

- Observing lists: several lists can be loaded at once, each drawn with its
  own label color. The list manager is a new frame, `fu_obslist`, inside the
  observing list window. Celeste saves the lists as `NumObslist` and one entry
  per list in `skychart.ini`; the single `listname` key of earlier versions is
  no longer read, so a list loaded before must be loaded again once.
- Labels can be drawn in a forced color (`cu_plot`), which the lists use.
- The settings compatibility version `cdcver` moves from `4.3t` to `4.3u`.
- Lazarus 2.2 build fixes, which do not change the Lazarus 4.8 build.

No delta line adds or removes license, copyright, SPDX or warranty text. The
new `fu_obslist.pas` carries the upstream GPL-2.0-or-later notice of 2013.

## Conflict resolution

There are two conflicts:

- `skychart/cdc.lpr`, in the `uses` clause: the fork retired `u_grappavar`
  ([grappa-retirement.md](grappa-retirement.md)) and upstream adds
  `fu_obslist`. The resolution keeps the retirement and adds `fu_obslist`.
- `skychart/pu_main.pas`, as the main form closes: the fork disbands the
  macOS chart tabs and upstream first asks to save a changed observing list.
  The resolution asks first, then disbands the tabs.

The delta reintroduces no retired component, encumbered unit or removed data.

## Licensing and gates

- REUSE: `.reuse/dep5` covers `fu_obslist.pas` with `pu_obslist.pas`
  (Copyright 2013 Patrick Chevalley, GPL-2.0-or-later) and `fu_obslist.lfm`
  with the other upstream forms. The changed `pu_obslist.lfm` gets a
  `.license` companion with its REUSE metadata and the dated modification
  notice, as the 4.3-5065 merge did for its forms. Every file has copyright
  and licensing information.
- ScanCode runs on the merged tree in CI.
- Edit-control probes: `fu_obslist.lfm` is a new UI root. It is in the UI
  manifest and loads with the others, but adds no cases to the frozen H1
  inputs, whose hash the recorded oracles pin (`POST_H1_ROOTS` in
  `tools/testing/edits_inputs.py`).
- Product versioning: `ProductUpstreamVersion` is `4.3-5070`.

## Footprint record

`config/upstream-merges.json` records this merge for the footprint gate. For
each of the 11 merged paths it lists the fork blob before the merge, the
merged fork blob, and the upstream blobs at `4.3-5065` and `4.3-5070`, read
from local Git objects. The gate now allows one reviewed fork edit per path
after each merge, so fork edits made after this merge are recorded with
`after_tag` `upstream/4.3-5070`.
