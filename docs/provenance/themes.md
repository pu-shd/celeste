<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Theme icon grants and corresponding SVG sources (T10.7)

All 816installed Breeze PNGs are recorded in data/themes.json with unchanged
size/hash, their matching SVG and its original hash, and their per-file grant.
The original corrispondenze.txt mapping and generateIcons.py establish the
16 pixel SVG/16 pixel PNG and22 pixel SVG/22 or 32 pixel PNG conversion, in both daylight
and night-vision variants. All 544corresponding SVGs remain in the source tree
and therefore in the fork source snapshot/corresponding-source archive.

The original theme COPYING lists the KDE-derived SVG names. Those icons use
LGPL-3.0-or-later, as the explicit Uri Herrera-and-others grant at the beginning
of LICENSE-KDE-BREEZE-ICONS states. Its view-mosaic exception applies only to
22 pixel SVGs (including their32 pixel PNG derivatives). The remaining icons use
Mattia Verga's explicit 2019 MIT grant in LICENSE-SKYCHART-BREEZE-ICONS.
Counts: 346 LGPL PNGs and 470 MIT PNGs. No license is inferred from the ambiguous
separate LICENSE file containing GPL 3 text. Both explicit grants remain unchanged.

Primary immutable source: https://github.com/pchev/skychart/tree/b2e4038f70bdff0cf994846aea39dff2c05a03bc/tools/data/Themes/src
KDE source identified by the original notice: https://invent.kde.org/frameworks/breeze-icons

The proof freezes the original five grant/mapping/generator files. REUSE metadata
records exact PNG/SVG paths, without editing image/vector bytes. The four older
arrow.bmp, compass.bmp, retic.cur and starshape.bmp assets are outside these
Breeze grants and remain NOASSERTION/pending. No general theme-directory grant
is invented. This completes one attribution group; other T10.7 data remain open.
