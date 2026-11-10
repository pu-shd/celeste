<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Project name and preserved evidence

The owner cleared NavCeleste and authorized renaming only the private fork from
pu-shd/catoastro to pu-shd/navceleste. pu-shd/cartes retains its repository name.
The old source URL is a permanent historical redirect and must never be reused.
The complete upstream/4.3-5056 merge and normal 4.3-5056-c2 VM/native gate passed
before any rebrand change, at fork307eb96dd4224264472e0098bdce9d66f0500dfc.

The owner explicitly requires T12.6 dated modification notices, CHANGES.md and
existing grant/attestation evidence to remain unchanged during rebranding. Thus
old contributor names in SPDX/date comments, .license companions and legal text
are historical authorship, not active product identity. Frozen original vectors,
scientific file-format producer/algorithm identifiers, clean-room test markers,
original recorder scripts and their provenance retain their original spelling.
The existing catoedits/recordsort implementations and signed attestations remain
unchanged. Existing issue URLs at the old repository remain valid redirect
references; the issue-URL parser accepts both spellings, for the same owner only.

Build environment inputs use the NAVCELESTE_ prefix. The build-only integration
change in skychart/Makefile.in is explicitly allowlisted. Original PO files use
an overlay; the branding footprint gate rejects direct PO edits even if listed.
All product identity belongs in the canonical branding unit introduced in T12.1;
other Pascal units reference it. Do not scatter product literals across units.

The immutable branding-baseline.json records all3460 upstream file identities
and their accepted prebrand state. The report lists the complete upstream diff,
prior retirements and the separate rebrand delta. Every rebrand upstream edit
requires a nonstale reason in config/branding-upstream-allowlist.json. The normal
local/container compliance run enforces this and exports build/branding-footprint.json.
Later upstream merges must review this list and explicitly establish a new
upstream/prebrand boundary; never silently refresh it or any license exception.

The active sorter test launcher consumes the renamed container/compiler inputs;
only these environment-variable names change. Original sorter implementation,
recorded vectors, original recorder scripts and attestation bytes remain intact.

The scientific input downloader's active HTTP user agent also reads ProductName
and ProductVersion from cu_branding.pas; it has no independent product literal.
Its original binary producer/algorithm tags and recorded scientific outputs are
preserved. Tests verify the real outgoing request headers against that canonical
unit, along with unchanged range/hash/cache checks. This changes no upstream
file, translation, data bytes, license exception or rebrand allowlist entry.
