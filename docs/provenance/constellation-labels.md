<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Constellation label positions

NavCeleste uses Olaf Frohn's original d3-celestial label positions with IAU
Latin names and designations. The author identifies the label positions as
his work and publishes the project under BSD 3-Clause. The corresponding
source contains the selected positions, the [snapshot manifest](../../data/sources/constellations/labels-snapshot.json),
and the original BSD notice in `NOTICES.txt`.
[d3-celestial source and credit](https://github.com/ofrohn/d3-celestial/blob/7e720a3de062059d4c5400a379146a601d9010e0/readme.md#files)
[Original BSD license](https://github.com/ofrohn/d3-celestial/blob/7e720a3de062059d4c5400a379146a601d9010e0/LICENSE)

The conversion selects the Latin name and position fields, wraps right
ascension into hours, and writes the application's semicolon-delimited label
format. It preserves all 88 constellations and both parts of Serpens. It uses
the standard IAU spellings Canis Major and Ursa Major. The 20 old localized
files leave both the installer and source. The application uses its existing
Latin fallback, and observers can still supply their own localized tables.
[IAU constellation names](https://www.iau.org/IAU/Astronomy-FAQs/Constellations.aspx)

Regenerate from the repository root with
`python -m tools.data_pipeline.constellation_labels`.
