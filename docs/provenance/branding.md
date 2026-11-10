<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Product identity and upstream merge boundary

The same footprint gate now writes `build/branding-footprint.md` alongside its
JSON result. CI publishes both in `compliance-evidence`. It lists the 17 branding
paths with their reasons, separately records exact scientific-feature edits and
their evidence, and inventories all earlier modified and retired upstream files.
The packaging repository's `docs/upstream-merge.md` describes how to use this
conflict surface before each whole-tag merge. The existing gate is unchanged.

The owner cleared NavCeleste and requires one identity definition, minimal
upstream changes and translation overlays. `skychart/cu_branding.pas` owns the
product name, bundle IDs, URLs, user agent, private directory and About text.
Callers reference these definitions rather than duplicating product literals.
Compiled unit names and scientific data formats need not be renamed to change
product identity. Historical author notices, CHANGES.md, clean-room attestations,
recorded vectors and serialized scientific producer IDs are not rebranded.

`tools/compliance/branding_footprint.py` compares every upstream file with the
pinned upstream/4.3-5056 inventory and the accepted prebrand fork snapshot. The
report distinguishes existing remediation from the rebrand delta, lists every
changed upstream file and rejects additions to that delta without an explicit
reason in `config/branding-upstream-allowlist.json`. Frozen notices and original
PO files cannot be allowlisted around their integrity checks. Later upstream
merges must preserve these boundaries; do not use global string replacement.

The first canonical-unit contract test failed before the unit existed. Native
branding vectors also recorded a missing-unit compile failure in a throwaway
Apple Silicon VM. Their successful isolated run is required alongside source
CI and the complete packaging VM/native build before acceptance. The native
harness checks distinct bundle IDs, network identity, translated product names,
private directory identity and retained author/independence text.

This first step only introduces the central unit and its tests. Application
callers, translation overlays, packaging and migration remain pending; it does
not claim the complete product has been renamed.
