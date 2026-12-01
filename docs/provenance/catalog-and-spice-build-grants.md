<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Catalog and SPICE build inputs

The [13 hashes](catalog-and-spice-build-grants.json) match the original files in
[SkyChart revision `b2e4038f`](https://github.com/pchev/skychart/tree/b2e4038f70bdff0cf994846aea39dff2c05a03bc).

- Seven files contain SkyChart's own make rules or instructions for its
  optional SPICE wrapper. The history records Patrick Chevalley and a spelling
  correction by `luzpaz`. The [SkyChart software grant](https://www.ap-i.net/skychart/en/documentation/software_license)
  covers these project files. The recipes invoke separately obtained CSPICE
  source, which carries its upstream terms.
- The outline projects and conversion note are Patrick Chevalley's CatGen
  settings and instructions. The main and addendum projects include changes
  from Mattia Verga. These files configure SkyChart's CatGen and are retained
  under the SkyChart grant. The projects and note contain conversion settings
  and text, while catalog rows carry the data grant.
- Mattia Verga's [SkyChart contribution `406f70a`](https://github.com/pchev/skychart/commit/406f70a15efdd124e82412a3795a4d182249aab6)
  supplies the fixed-width OpenNGC addendum with the main OpenNGC input and
  their paired CatGen projects. The [publisher's OpenNGC license](https://github.com/mattiaverga/OpenNGC#the-addendum)
  explicitly covers the addendum as part of the catalog under CC BY-SA 4.0.
  The fixed-width adaptation keeps that grant and its existing
  [conversion attribution](openngc.md).

The sidecars record author credit and the exact grant. The input and project
bytes remain unchanged.
