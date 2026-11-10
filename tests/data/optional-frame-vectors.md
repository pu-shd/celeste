<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Actual catalog settings refresh regression

Recorded before correction: the optional action mutates ccat, then invokes the
main Apply callback. ApplyConfigCatalog calls ActivateGCat, which reconstructs
ccat from the old visible grid and overwrites the new private primary and
supplement disable. Closing with OK repeats the overwrite.

Create the actual catalog settings frame using owned free catalogs; initialize
the visible grid, select a new private primary in ccat and disable Brgt. Invoke
the real installation-complete callback, with an Apply handler that calls actual
ActivateGCat. Require one Apply call, the new path in both grid/config, Brgt
inactive and unsearched, and retention after a subsequent ActivateGCat.
