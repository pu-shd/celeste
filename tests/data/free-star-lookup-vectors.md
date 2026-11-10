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
