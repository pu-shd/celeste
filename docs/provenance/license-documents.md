<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Original license-document copying permissions

The files `skychart/gpl.txt`, `skychart/library/catalog/gpl.txt` and
`skychart/library/wcs/COPYING` are complete original license documents. Their
original FSF copyright notices expressly permit verbatim copying and
distribution of the license document, while prohibiting changes to it. They
remain byte-identical to the scanned, pinned source and are retained in full.

ScanCode correctly identifies the licenses described by these documents as
GPL-2.0-only or LGPL-2.1-only. That classification does not describe the separate
permission to copy the license document itself, and it does not select a
license for adjacent source files. The documents, byte hashes and
raw scanner expressions are recorded in `config/license-document-grants.json`.
The document-specific interpretation records their express copying permission
as `LicenseRef-Verbatim-License-Text` and labels their kind `license-document`.

The compiled-code allowlist is unchanged. That interpretation cannot be used
for a C or Pascal source file, another document, changed bytes, a different
scanner expression or altered supporting evidence. Tests retain the requirement
for a substantive compiled-source inventory and reject each of those cases.
The application/library review remains open for other findings; no general
GPL-2.0-only program-combination approval is inferred.

## Original libsql Modified Artistic License document

The original libsql CVS package contains `ModifiedArtisticLicense.txt`
revision 1.3, tagged `v0_76`. Its full text from the published CVS repository
matches the retained copy byte for byte, with SHA-256
`d9007a720dbf0cebe09586b2828a0891a35c1a18bf7b4b855438db7c6c215720`.
The CVS export used for comparison has SHA-256
`947f6e3b45aebd95f8cc80387c3a086c2d55f0760921383baab0beb3509a1113`.
[Original libsql source repository](https://sourceforge.net/p/libsql/code/)

The document defines the package as the collection of files distributed by
its copyright holder. Section 1 permits copying the package source with its
copyright notices and disclaimers. The fork retains that original document
with the source it accompanies. The existing section 9 election governs the
modified libsql code. [Libsql fork election](libsql.md)
