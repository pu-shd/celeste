<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Maintainer's English program-resource templates

`tools/data/language/skychart.po` and `skychart.en.po` are English program
resources derived from the already reviewed `skychart/u_translation.pas`
resource unit. Its existing exact grant record in
`source-license-elections.json` establishes GPL-2.0-or-later from the original
maintainer's program grant. This review applies that grant to the copied
English program-resource text, not to translations supplied by other authors.

Each PO contains exactly the same 1576 English message IDs as the resource
unit's complete string-literal definitions. The base template has no translated
text. Every entry in the English locale additionally references the exact
matching original resource identifier. Its original header credits the
maintainer for the English resource work. Three legacy display variants are
recorded and tested explicitly: a shorter creator-display string, correction
of `Diconnected`, and omission of the period in `M.`. They remain unchanged as
part of this maintainer-authored English program resource; no additional
translator or observational dataset is brought into this approval.

`english-resource-grants.json` binds both exact original PO hashes and the
reviewed resource-unit identity. Tests independently parse the Pascal string
literal declarations without executing Pascal, compare all 1576 IDs and every
English resource reference, and reject unexpected translation variants. The
base and English locale receive GPL-2.0-or-later REUSE metadata with original
credit retained. Only the installed English locale is removed from pending
data rights. This establishes neither German/French/other translation grants
nor a directory-wide license for data.

No PO or resource-unit bytes change. Selecting the approved English resource
for product overlays produces byte-identical overlay output, verified in the
regression test. Original translator and creator credits remain in the source;
the task does not alter About text or replace any upstream PO header.
