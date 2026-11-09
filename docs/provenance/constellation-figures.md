<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Retired named constellation figures (T10.5)

Remove the five bundled Rey, Tirion and Astronomy Magazine line/coordinate files,
and the three corresponding retained raw source/readme/spreadsheet files. Their
recorded paths, pre-removal sizes and hashes are in
`tests/constellations/retirement.json`, authored before removal. No new grant or
permission is claimed. The source history preserves provenance; the new source
snapshot and application omit the unreviewed datasets.

Keep the IAU line set and both project-default line/coordinate files byte-for-byte;
the same vector freezes all three hashes. Their attribution review is T10.7.
The existing UI uses a file picker for *.cln, not a hardcoded style list, so its
bundled choices now consist exactly of those three retained files. User-provided
figure files remain selectable. No numeric widgets, LFM bytes or parser are changed.

Remove the obsolete Tirion filename alias in configuration loading. The existing
IAU default and FileExists guard remain: a saved path to a removed bundled file
leaves the current/default selection intact. No absent file is manufactured.

All five removed installation paths are removed from data.lst, the complete data
manifest and frozen pending-rights inventory. Only resolved/deleted REUSE rows
are removed, without additions or rehashes. The historical T4.1 installer-list
vector is unchanged. Its assertion still checks the entire ordered list exactly,
with the five explicitly authorized T10.5 retirements subtracted and all three
required ephemerides retained. The DSS vectors are unchanged. This permits the
requested retirement, not arbitrary list drift or unrelated deletion.

First-red tests require file absence, unchanged kept hashes, exact picker choices,
configuration fallback and complete installer coverage. CI/native acceptance pending.
