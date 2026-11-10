<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Product translation overlays

These separate PO files override only the six product-facing resources in
u_translation. Their @PRODUCT_NAME@ placeholder is resolved by cu_branding;
there are no product-name literals in the callers. Original upstream PO files,
translator headers and author credits are retained. The application installs
these overlays in a separate branding directory alongside its shared data.
The existing data provenance inventory and its pending findings are unchanged.

Regenerate with `.venv/bin/python -m tools.compliance.branding_overlay` from the
source root. Every committed overlay must match this generator and the current
recorded grants. Approved GPL-2.0-or-later translations retain their translated
message text with the product token substituted. Where the source translation's
grant is still pending in data/PROVENANCE.json, the six product messages use the
application's English source text. This does not claim a new grant for pending
translations. All other messages continue to use the original language file.
Product titles are the same proper name in every language. A localized title
that cannot be identified safely also falls back to the English product message.

The overlay loader requires the English overlay, validates language selectors,
uses the selected language or language-family fallback and changes only matched
resource entries. Native vectors test both a previously translated unrelated
message and author attribution after overlay application and language changes.
The initial partial-table implementation reset the unrelated translation;
that regression is explicitly covered. The original PO footprint stays frozen.
