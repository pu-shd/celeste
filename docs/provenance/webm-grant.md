<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# WebP loader's original WebM terms

The exact original `skychart/component/bgrabitmap/libwebp.pas` header credits
Google and explicitly refers to the WebM software license and Additional IP
Rights Grant. The former is Google's BSD-3-Clause grant. The latter is a
separate patent grant with its own stated scope and patent-litigation
termination provision. It is retained in full, not treated as an unknown or
proprietary copyright restriction and not omitted from legal material.

The FSF's primary license-compatibility list expressly assesses WebM's modified
BSD license together with that additional patent grant as GPL-compatible.
This finding uses that documented assessment and the wrapper's exact original
license references; it does not assert patent coverage for unrelated codecs,
implementations or modifications outside Google's grant.

The source-grant inventory binds the unchanged loader bytes and raw ScanCode
expression. Its elected copyright terms retain both BSD-3-Clause and the
existing version-specific BGRABitmap modified-LGPL grant. REUSE metadata also
records the additional patent grant, whose complete terms are in
`LICENSES/LicenseRef-WebM-Additional-IP-Grant.txt`. The original BGRABitmap
licensing, Google copyright, source header and disclaimers are preserved.
No compiled-code license identifier was added to the general allowlist.

Primary evidence, retrieved 2026-11-11 (raw retrieval identities are recorded in
`webm-grant-evidence.json`):

- https://www.webmproject.org/license/software/
- https://www.webmproject.org/license/additional/
- https://www.gnu.org/licenses/license-list.html#WebM

The dependency's complete notices are automatically included by the existing
legal-assets collector, which copies all source `LICENSES/` files. This review
does not introduce or execute a WebP binary or change any loader code.
