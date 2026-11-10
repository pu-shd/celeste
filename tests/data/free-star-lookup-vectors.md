<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->

# Recorded lookup vectors before implementation

The real-input test covers every HR key in both retained constellation
connection files (820 unique keys): each must resolve to its recorded Gaia
source ID or one of the selected70 BSC facts. The actual native reader must
preserve Gaia epoch2016/mG and BSC epoch2000/mV, finite positions and exact IDs.
HR99999 must fail. Endpoint elapsed-year vectors at2026 are10 for Gaia2016,
26 for BSC2000, and34.75 for a legacy endpoint with fallback1991.25.
The connection files remain byte-for-byte; only lookup and per-endpoint epochs
are added. No Hipparcos/Tycho observation enters these vectors or catalogs.

Application integration vectors, recorded before wiring: a fresh configuration
selects the bundled Gaia primary and the70-record bright supplement. A missing
old bundled xhip path falls back to Gaia; an existing custom primary remains.
The owned supplement is registered once, and an explicit saved disable remains
disabled. Both retained HR connection files must load every segment with endpoint
epoch2016 or2000 matching its resolved catalog record. Named HR lookup uses the
same complete identifier map. Unknown-motion flags remain unknown on rendering
records. Two independent copies of each mixed-epoch segment use elapsed years10
and26 at2026 rather than a shared elapsed time. Legacy coordinate-only segments
remain outside this proper-motion path. No settings schema/version is changed.
