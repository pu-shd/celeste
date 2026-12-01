<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Reviewed offline documentation

Two original NavCeleste documents provide release notes and an offline VarObs
quick start. The `install_doc` and `install_win_doc` targets stage only those
reviewed source files. The corresponding-source export uses the files from
Git and can run without fetching a wiki export or a publisher's archive.

The Observatory editor opens the [GeoNames feature code reference](https://www.geonames.org/export/codes.html).
VarObs opens its offline guide and falls back to the product help page if its
documentation was not installed. General chart help retains its existing online
fallback. The retired legacy documentation, wiki export tools and their
styles and images have their exact retired hashes in the rights ledger.
