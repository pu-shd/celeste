<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Theme graphics and native fallbacks

NavCeleste uses the existing vector compass, direction arrow and platform
crosshair cursor when its optional bitmap theme files are absent. The default
installation now takes those paths. The old `arrow.bmp`, `compass.bmp` and
`retic.cur` had unresolved grants and leave the installer and corresponding
source. The optional file-loading paths still accept artwork supplied by users.

The source tree also retires unreferenced theme artwork and file-manager
metadata. None is a source for the 816 installed Breeze icons. Those icons,
their 544 source SVGs and the complete original MIT and LGPL notices retain
their recorded identities. The theme generator uses a fresh index constructed
from the approved inventory. All 136 icon-to-SVG pairs match the old index.
The new index orders entries by identifier and retains the original two-column
format required by Mattia Verga's generator.

This change follows the locale cleanup recorded in [Reviewed locales](reviewed-locales.md).
The installer list includes both retirements. The rights ledger preserves the
former path, size and digest for every retired installed file.
