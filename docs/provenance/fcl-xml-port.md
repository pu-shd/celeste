<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# FPC XML reader port (T2.2)

The destructor.de no-fee parser directory is removed, including its two units,
package and make metadata. All VO and SAMP callers use the FPC fcl-xml
XMLTextReader through the new cu_xmlreader event adapter. No old parser code
was reused in the adapter. The original callers retain their copyright and
GPL notices. FPC fcl-xml uses the FPC modified LGPL with the static-linking
exception, as supplied by the pinned FPC toolchain.

The adapter coalesces adjacent text/CDATA/entity tokens, supplies decoded UTF-8
attributes, emits start/end for empty elements and supports early metadata stop.
It rejects DOCTYPE (internal or external) before resolution; supported recorded
VO and SAMP inputs need no DTD. It installs no file or network entity resolver.
New malformed-document and event tests supplement the original 307 assertions.

Package references and compiler paths are updated. Two previously unlicensed,
automatically generated top-level component descriptors were regenerated from
functional package names/build options; the new descriptors carry the new
contributor GPL-3.0-or-later grant. This does not relabel the old unknown files
or broaden their frozen exceptions. Deleted parser exceptions are removed.

Validation evidence is recorded in [Cartes #12](https://github.com/pu-shd/celeste-archive/issues/72) and the task PR before merge.
