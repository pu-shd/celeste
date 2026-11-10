<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Product-only translations and About draft (T12.3)

The product name is defined only by cu_branding.pas. Forty-three separate PO
overlays use a product token and override six product-facing resources. Upstream
PO files and u_translation.pas remain byte-identical. The latter also preserves
its existing exact-byte source-license election; no grant or exception inventory
was rehashed. The main form applies the overlay when refreshing its language.
Only established GPL translations are reused. Pending-grant translations receive
an English fallback for these six messages; all other existing translations and
translator credits retain their original path. See branding/README.md.

An isolated native first-red run recorded the missing overlay unit. A later
regression exposed that TPOFile.Translate returns original English for an absent
entry, which would reset unrelated translations. The loader now checks for an
actual identifier/original match before returning any replacement to the RTL.
The final ten actual native checks pass: pretranslated unrelated text and author
credit survive application and language changes, selected/fallback languages
resolve the product token, invalid selectors and missing overlays are rejected.
Public documentation was checked against the pinned Lazarus implementation and
FPC RTL; no private resource-table interfaces are used.

About and splash use the central identity and retained upstream attribution.
The About author list retains the original author/translator list and adds the
fork contributors and independence statement. Required RemObjects Pascal Script
credit and its link are unchanged. Existing widget vectors remain mandatory;
a separate actual-form branding program checks title, attribution, contributor
credit, independence/support strings and language refresh. These are drafts for
owner review; no icon approval is implied.

The complete local suite passes314 tests, no skips. The existing561 REUSE and186
pending data findings remain explicit and release_approved=false. The upstream
footprint allowlist has five files: Makefile.in, install_darwin.sh, pu_main.pas,
pu_about.pas and pu_splash.pas. The baseline and all frozen notices/CHANGES are
unchanged. Exact-head fork CI, actual About widget execution and a complete
packaging VM/native build are still required before task acceptance.
