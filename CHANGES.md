<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Changes from SkyChart 4.3-5054

Modified by catoastro contributors, 2026.
Original imported commit: b2e4038f70bdff0cf994846aea39dff2c05a03bc.

This provisional fork retains the current product name while the owner defers W12.
Original copyrights and grants remain intact. Changes include native HTML help,
FCL XML, clean-room sorting and enhanced edits, SQLite-only database support,
independent vector math, GPL SCAMP WCS polynomials, and an independent LCL CheckLst
adapter. Remove the undocumented DSS CD-ROM library and plan404; replace planet
fallbacks with fitted JPL DE441 data, preserving accuracy gates. Remove optional
GRAPPAVar integration and undocumented variable/constellation examples.

Replace undocumented Milky Way imagery with reproducible Gaia DR3 density data;
regenerate Earth and planetary textures from recorded public product inputs.
Retain catalog, font, translation and theme attributions and preferred sources.
Build OpenSSL, xplanet and image dependencies from pinned source in isolated
Apple Silicon macOS VMs. Retain Pascal Script with its required visible credit.
Add compliance inventories, strict link maps, license evidence and behavioral
fixtures. Detailed histories and provenance are in docs/provenance and the
reviewed fork pull requests; unresolved rights remain explicitly tracked.

Every changed file from the original imported tree has a dated notice in a valid
source comment or its co-located .license companion. Companions preserve binary,
serialized project/data formats and their recorded hashes; they retain the file's
existing license and copyright metadata. New files carry their own dated SPDX
attributions. Retired paths are recorded by the modification-notice check against
the frozen original Git blob inventory. Recorded test fixtures are preserved.
No original author endorsement is implied.

On 2026-11-09, merge upstream SkyChart4.3-5056 (peeled commit96b9810c):
correct Sesame mirror request formats/XML negotiation and update the Celestrak
visual-TLE endpoint. Preserve all fork replacements and frozen original evidence.
Add native URL vectors extracted from the actual application construction block.
