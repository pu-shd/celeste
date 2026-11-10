<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->

# Product network identity (T12.5)

cu_branding.pas owns product identity, URLs, SAMP description and the user-agent
function. Download callers reference it. The reusable download component exposes
a generic default; the application sets it before initialization. Four original
form resources retain their exact upstream bytes: their serialized Skychart/4
placeholder resolves to the configured default in the setter. Explicit custom
user agents remain supported. SAMP metadata is set before any hub registration;
the upstream icon URL is cleared and documentation points to product help.

Home/support actions target the fork. The software-update action opens the
canonical releases page rather than querying the upstream version text service
or pretending a new release endpoint already exists. The companion home action
uses the same identity. Offline documentation is retained; when absent, the
product help adapter gives the viewer a node with the exact central URL,
preserving its fragment as well as avoiding obsolete upstream topic suffixes. It preserves the component name, database ID, owner,
viewer callback and registration. The pinned upstream HTML helper and frozen UI
form inventory are unchanged; no grant hash or original modification notice is
rewritten. No upstream PO or form string is edited.

The explicit upstream footprint allowlist has17 files for this branch (11 from
the preceding product/UI work and6 download/help/companion caller files). The
mandatory report against upstream/4.3-5056 enumerates every file and rejects any
unlisted change, retired-file resurrection, original PO change or notice edit.
The new adapter is separate from the upstream implementation.

Retained upstream-hosted data endpoints are intentional sources, not product
identity: geographical gazetteer/GeoIP data, DeltaT/leap-second/IERS tables,
optional catalog indexes, Jupiter GRS data, preprocessed asteroid elements and
asteroid lightcurve data, plus explicitly selected upstream PDF documentation.
Their existing u_constant declarations remain auditable. Author contact URLs,
scientific source attribution and generic component/demo defaults remain
historical provenance. The application overrides SAMP defaults before use.

Validation includes test-first caller/URL inventory, native dialog user-agent
checks (including serialized-placeholder and explicit-custom cases), and a
capturing HTML viewer that checks actual online and offline URL routing without
opening a browser or contacting a third party. Complete fork CI and the normal
VM/native candidate gate are required before acceptance.
