<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Optional original Hipparcos contract and recorded vectors

This component implements the public CDS I/239 fixed-record format. It reads no
Hipparcos/XHIP converter implementation. Public format documentation, exact source
URLs, source/readme hashes and terms are in data/optional/hipparcos.json.
The application always constructs ProductionHipparcosSource; no environment or
hidden command-line option changes its original-source pins. Native tests may
inject an owned downloader/local original-source mirror, as the owner authorized.

Before any download or new installation directory, display the complete ESA
CC-BY-NC3.0IGO terms, non-commercial limitation, license link and ESA1997/SP-1200
citation. No is the default/cancel action. Declining creates/downloads nothing.
After explicit acceptance: private owned staging only, validate the original
53316318-byte source SHA before parsing, then invoke the bundled canonical
ARM64 Catgen through an argument list, never a shell. Reject links, executables
as data, partial/truncated records, invalid numbers, duplicates, count/hash
mismatches and unsafe output. Do not overwrite an altered existing installation.
Record source URL, UTC acceptance date, terms SHA, product/converter identity,
input SHA, exact converted output hashes and local NOTICES before atomic install.

Input has118218 records, each450 printable ASCII bytes plus LF. HIP occupies
columns9..14; V42..46; RA52..63; DEC65..76; parallax80..86;
pmRA*cos(dec)88..95; pmDEC97..104. Coordinates are ICRS, epoch1991.25,
equinox2000.263 rows lack position and proper motion; the one missing V row is
among those263. Therefore117955 rows are selected, with no fabricated position,
motion, parallax or V. All selected source rows have measured motion/parallax;
negative measured parallax is retained. Maximum V14.08 is included. Source HIP
IDs reach120416 and are not consecutive. Store IDs as text to retain full search
keys; record observed V and epoch1991.25, not Gaia G/epoch2016. Convert mas/year
and mas to arcseconds only through explicit Catgen scale0.001.

Recorded owned synthetic parser vectors before implementation: two selected
observations HIP1 (RA359.99,DEC-30,V-1.44,pmRA-500,pmDEC300,parallax-0.25)
and HIP42 (RA10,DEC90,V8.25,measured-zero motion/parallax); one unselected
position/magnitude-missing HIP333. Preserve source bytes and measured negative
values. Reject wrong SHA/size/record width, duplicate IDs, NaN/infinite/out-of-range
positions, partial motion, count mismatches, linked sources/outputs and existing
output collisions. Native conversion must read all selected records and query
both complete IDs. Production vectors compare every117955 converted observation
with the pinned original inside the VM, exporting only aggregate proof.

The optional catalog replaces the primary view to avoid duplicate Gaia stars;
the bundled free HR resolver remains available for constellation references.
When installed, actual About widgets and a local NOTICES show the required
credit. Defaults, app/DMG/source/release assets contain no optional NC payload.
Native tests execute both actual consent actions, private conversion and actual
chart rendering; no test records owner manual acceptance or publishes anything.
