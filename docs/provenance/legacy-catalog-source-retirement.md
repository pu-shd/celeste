<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Legacy catalog conversion material

The [release rights review](https://github.com/pu-shd/celeste-archive/issues/109)
retired 174 files in 25 superseded catalog conversion directories under
`tools/cat`. They include historical source observations, correction tables,
sample inputs, conversion tools and project configurations with undocumented
redistribution terms. The rights ledger records each original SHA-256 and the
footprint gate records each original Git blob identity. The original private
development history retains the files and all contributor notices.

The 1.0 installer uses the generated Gaia and bright-star catalogs, OpenNGC,
OpenNGC outlines and the Gaia Milky Way density products. The corresponding
source tree retains the material for those catalog builds. The app and CatGen
continue to accept catalogs supplied by the user. Legacy add-on installers use
external archives and require their own redistribution decisions before any
Celeste distribution includes them.

The regression compares all installed catalog source paths against the retired
directories and confirms the installed catalog inventory. The installed data
manifest and the CatGen program are byte-identical to their pre-retirement
versions.
