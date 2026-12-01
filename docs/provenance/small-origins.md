<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Small component origins (T8.4)

The exact historical file identities and primary references are recorded in
[small-origins.json](small-origins.json). This inventory records provenance and
separates existing notices from newly established evidence. It does not assert
that an author history entry grants permission, that a bundled license text
alone applies to every file, or that published equations establish independent
implementation. This initial inventory predates the owner-authorized replacements summarized below.

## Established grant and preserved expression

The unzip adapter names FPC paszlib miniunz as its origin. The pinned FPC source
12e49a77d1c5b801fe8e4a2f77df27aa3dce848b has the original Pascal example and its
same-package readme. That readme explicitly grants the standard three-condition
Zlib terms, copyright1998–2000 Jacques Nomssi Nzali. The example credits Gilles
Vollant and its Pascal translator. The full original notice is now retained in
the adapter, which is plainly marked as modified. Project modifications retain
the application's GPL-2.0-or-later grant; inherited example terms are retained as
an AND expression. A regression verifies the entire preexisting adapter byte
sequence remains unchanged following the new notice. Only this resolved file's
REUSE and ScanCode exceptions were removed; no exception was rehashed or added.

The former bundled tzutil.pas matched SHA256
6cf01e2b4ba51dbdf68ddf2712b39faaf4dd00e0bd88e1da41f313bbee207a40
at Synapse maintainer commit725b0573baed401bc7405556de0cde34b5b6baaa.
Its package README explicitly contains BSD-3-Clause terms, consistent with the
existing DEP5 entry. The source credits Tomas Hajny; its original expression
and attribution were retained in that baseline. The current fork uses the
[Free Pascal RTL replacement](timezone-polynomial-retirement.md).

## Retained existing evidence and open scope

cu_plansat/tass17 retain their Xplanet/Patrick Chevalley attribution and existing
GPL-2.0-or-later notice. The original comments identify TASS17 and GUST86 theory
translations; they are not newly written independent implementations. VI/42 is
Nancy G. Roman's1987 constellation identification catalogue/program, with357
B1875 boundary rows and original FORTRAN/C versions, as described by CDS.
Existing project metadata is retained. vosamp and cdccomponents are generated
Lazarus registration wrappers; the former compiles separately attributed SAMP
units, and the latter has an empty registration procedure.

poly.c's exact bundled bytes match the WCSTools mirror and almost all tokens
match the2009 author SCAMP source. The later author SCAMP version explicitly
allows GPL-3.0-or-later but materially differs. This inventory does not silently
apply a later file's grant to the entire old version. No SPDX grant is invented
for that unresolved file. passpice is a project SPICE wrapper, not automatically
NASA public-domain code. GRAPPAVar's header says based on Marc Serrau examples;
its article allows free information/data use and requires publication citation,
which is not represented here as an explicit license for every software sample.
UnitParser's historical README carries terms differing from the current runtime
license; generated CheckLst output needs its own justified scope assessment.
These files retain their original notices and unresolved baseline findings.

The broader headerless/generated source inventory and remaining rights questions
remain T8.4 work. This partial provenance/notice correction does not close T8.4,
assert release-wide license cleanliness, approve any baseline exception or waive
REUSE, ScanCode, link-map, build or native gates. Reimplementation from papers
requires the owner's express instruction under T8.4 and has not been performed.

## Current replacement resolution (2026-11-09)

The initial unresolved findings above describe the historical originals; their
identities remain frozen in small-origins.json. The owner subsequently explicitly
authorized replacement, superseding the earlier permission-wait state.

- Used WCS polynomial implementation: replaced by the exact explicitly GPL3+
  SCAMP2010 sources, with all462 original observations matching under identical
  compilers on Linux ARM64 and macOS ARM64. See [poly.md](poly.md).
- Optional GRAPPAVar integration: removed after freezing original identities,
  preserving normal Gaia stars and explicit user data. See
  [grappa-retirement.md](grappa-retirement.md).
- UnitParser CheckLst adapter: replaced through separate specification, review
  and isolated implementation processes. Its replacement matches both original
  VM fixtures exactly, including native binding checks in both Cocoa handle
  states. The existing unsupported arm64 Pascal Script native-call bridge is
  explicitly retained as a limitation. See [checklst.md](checklst.md).
- The two project integration wrappers passpice.c and CDCcomponents now have
  bounded maintainer GPL2-or-later grant evidence and SPDX metadata; every
  original code byte is retained. This uses the explicit published program
  grant plus project authorship/role evidence, not history alone or a NASA
  public-domain assertion. See [project-wrappers.md](project-wrappers.md).

Only the specifically resolved exceptions were removed. Full integration CI,
application VM build, automated-native launch and strengthened link-map checks
remain necessary for task acceptance. Global source/data exceptions outside this
scope remain visible for T13.4; this record does not approve them or claim a
release-wide clean license scan.
