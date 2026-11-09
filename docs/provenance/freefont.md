<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# GNU FreeMono Bold source and grant

Modified by catoastro contributors,2026.

The retained299136-byte FreeMonoBold.ttf contains an explicit GNU FreeFont
GPL3-or-later grant with the font embedding exception in its name table.
Original copyright credits2002-2012 GNU FreeFont contributors. The original
font bytes/SHA256 remain unchanged. Full GPL3/Font-exception-2.0 texts and
NOTICES.txt credit are retained. Its original hash is in data/font-source.json.

Primary reference: Debian fonts-freefont20120503-4, archived source and binary
package over HTTPS. The official binary's corresponding font differs only in
the head checksumAdjustment/created/modified fields and resulting head directory
checksum. Zeroing only those fields makes every byte identical: all glyphs,
metrics, names, mapping, hinting, layout and every other table byte are exact.
This provenance comparison never replaces the full original installed-font SHA256
gate. The earlier GNU release binary differs in136 combining-mark advances and
was rejected as an exact binary reference.

Preferred SFD source, Makefiles, generation scripts and Debian package rules are
retained unmodified under data/sources/freefont: original source tar.xz, Debian
source delta tar.xz and original.dsc. Both archive hashes/sizes match the.dsc
Checksums-Sha256 section. Source includes sfd/FreeMonoBold.sfd. A TTF is not
represented as its own preferred source. URLs/hashes are in data/font-source.json.
No font build script or package maintainer script was run on the operator.
