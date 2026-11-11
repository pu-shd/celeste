<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Exact component grant review for #49

This review resolves 37 existing ScanCode findings using original positive
grants and the already exercised libsql election. It changes no application
source, grant text, compiled-code allowlist or raw scanner output. Each entry
in `source-license-elections.json` binds the exact original bytes, observed
ScanCode expression, elected expression, reason and supporting evidence.
The complete inventory and supporting files are independently hash-pinned by
`tools/compliance/source_grants.py`. Changed source, expressions or evidence
fail; an unknown file cannot borrow another record's grant.

| Scope | Files | Evidence and outcome |
| --- | ---: | --- |
| libsql | 17 | Original package `readme.txt` expressly declares Modified Artistic terms and GPL election; section 9a of the retained MAL, the existing owner-authorized `NOTICES.txt` election and package provenance establish GPL-3.0-or-later. `utf8util.pas` additionally expressly permits GPL relicensing. |
| MultiFrame | 5 | Original package readme and two implementation headers expressly grant LGPL version 2 or later plus the full independent-module linking exception. This covers the component include and generated package unit; no text is borrowed from an unrelated library. |
| UniqueInstance | 5 | Original package `.lpk` declares modified LGPL; both implementation units retain the full version-2-or-later grant and linking exception. The exact package and component source files are recorded. |
| Synapse | 3 | Original package README grants BSD-3-Clause for `kylix.inc` and the generated `laz_synapse.pas` package unit. JEDI's own original header expressly offers LGPL instead of MPL; the LGPL option is used. It does not require relicensing MPL-only code. |
| WCSTools | 4 | `fortwcs.c`, `imhfile.c`, `webread.c` and `worldpos.c` retain explicit LGPL-2.0-or-later headers. The first two also retain the same Smithsonian owner's permissive notice; `webread.c` explicitly identifies its public-domain helper routines. The history citation in `worldpos.c` does not supersede its operative LGPL grant. |
| Form resources | 3 | The exact matching About/splash units grant GPL-2.0-or-later and include their paired `.lfm` resources. Embedded license-display strings are UI content, rather than separate operative grants on those resources. |

The libsql election applies to the existing MAL-governed source set already
identified by its provenance and REUSE metadata. It does not claim to relicense
the MAL document itself, invent a grant on an unrelated dependency or restore
the removed MySQL backend. All original creator notices remain intact.
For `utf8util.pas`, mentions of compatibility with GPL/LGPL/BSD describe the
explicit MAL grant; they do not impose three additional conjunctive licenses.

The MultiFrame `MultiFrame.pas` file includes separately permissive XML-related
code in addition to the component grant. Its recorded expression preserves
that additional MIT choice, rather than dropping the separate notice.

The UniqueInstance linking permission is retained in full; no exception is
assumed merely from the word LGPL. JEDI's alternative LGPL has no version
restriction in its grant; selecting LGPL-2.1-or-later uses that alternative,
and its original MPL notice is preserved without being selected. The compiled
allowlist continues to reject MPL-1.1 and unknown classifier identifiers.

Unresolved records stay explicit. In particular, the MAL document and its
custom-license sidecar, Synapse's separately credited `tzutil.pas`, WCSTools
files without an established original grant (including the SOFA-derived
files), old source artwork, and sample Qt clients receive no blanket approval.
Original license documents and a binary editor-recovery artifact are also
tracked separately from executable source; they are not silently ignored.
No clean-room implementation was derived from upstream code during this review.
