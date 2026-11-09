<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# BGRABitmap's actual published grant

The vendored package identifies version11.6.6 in bgrabitmappack.lpk and
bgrabitmaptypes.pas. Its README references COPYING.modifiedLGPL.txt, omitted
from the vendored subset. The previous compliance metadata supplied a different
standalone LGPL3 exception; that is not the publisher's actual grant.

Retrieve original v11.6.6 from bgrabitmap/bgrabitmap commit
6ada359c45fe2230b8af6e108bd6c660bf9202ec. COPYING.modifiedLGPL.txt explicitly
applies to all units and gives the independent-module linking exception.
COPYING.LGPL.txt is GNU LGPL version3. Both complete texts are retained verbatim,
with original filenames identifying each section, in
LICENSES/LicenseRef-BGRABitmap-11.6.6-Modified-LGPL-3.0.txt. Their exact upstream
SHA256 values, retrieval sources and the178-file inventory are recorded in
bgrabitmap-grant.json. Retrieved2026-11-09. Primary source:
https://github.com/bgrabitmap/bgrabitmap/tree/6ada359c45fe2230b8af6e108bd6c660bf9202ec

This corrects metadata for the plan's retained BGRABitmap library; it does not
assert LGPL3-or-later or grant ownership of other contributors' material. The
original libavif API's BSD2 terms and Joe Drago copyright remain separately
recorded, with full BSD2 text and notice. All other original notices are intact.

Tests freeze the pre-change full hashes and reconstruct every original source
byte by undoing only the explicit SPDX substitution and newly added dated
comment. No program body changes. The gate pins the original inventory, current
full hashes, actual grant and exact raw ScanCode classifications. Changed source,
scope, classifier expression or evidence fails. The old exception-only identifier
and its incorrect standalone text are retired;17 resolved ScanCode exceptions
are removed without rehashing or adding exceptions. Owner O4 scope is unchanged.

The actual copyright-holder grant and full LGPL3 text replace the incorrect
metadata atomically; package-level wording is not applied to unrelated checkouts,
external libraries, or undocumented data. Other unresolved rights stay visible.

The pre-change representative bgrabitmap.pas full SHA93d026349c9018e6adf2386334fafea588ffb3160e4057c94d3555fecd3bc2b5
is identical to the exact v11.6.6 published unit, including its original standalone
SPDX identifier. The correction maps that ambiguous identifier to the author's
complete published two-file grant; its original spelling and full file identity
remain in the immutable pre-change inventory. Original copyright and program
body bytes are preserved, and no new permission is asserted.
