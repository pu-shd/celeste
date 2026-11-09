<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Project integration wrapper notices

The maintainer's [Software License page](https://www.ap-i.net/skychart/en/documentation/software_license)
expressly publishes Cartes du Ciel software under GNU GPL version2 or any later
version, copyright Patrick Chevalley. This is a software grant; the wiki content
license in the footer is a separate statement. Retrieval hash/date and original
file hashes are recorded in project-wrappers.json.

The project history attributes the CSPICE caller wrapper passpice.c to Patrick
Chevalley, introduced a453f9881c3593dfe0846efb8dce6b8fece61df1 and revised
cefddfb7f60be1f81c96fdd703f7866edb385fc4. It supplies SkyChart's calling/data
interface, error handling and calls to the CSPICE API; it is not a NASA-authored
SPICE implementation. No NASA public-domain claim or license for CSPICE itself
is made here. Any CSPICE dependency retains its own separate requirements.

The CDCcomponents unit is the project's Lazarus package registration wrapper,
with an empty Register procedure. Its introduction and subsequent project
configuration revisions are attributed to Patrick Chevalley (f598655e, f1bf75c2,
3e52a95f). The automatic-generation comment remains byte-identical. This does
not assign the program's GPL to Lazarus libraries or other generated adapters.

The bounded applicability inference combines this explicit maintainer software
grant with the two files' project integration roles and maintainer histories;
history alone is not a grant. It is not extended to third-party algorithms,
UnitParser output, GRAPPAVar-derived examples, catalogs, fonts or imagery.
Those have separate provenance/replacement records. New SPDX metadata identifies
GPL-2.0-or-later for these two project wrappers only. No new original-author date
is invented. Tests prove every original source byte survives after the metadata
banner, and only these resolved REUSE/ScanCode exceptions are removed.
