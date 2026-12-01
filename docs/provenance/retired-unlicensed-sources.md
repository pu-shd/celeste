<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Retirement of superseded source inputs

The release source tree omits three groups of historical files reviewed under
[#109](https://github.com/pu-shd/celeste-archive/issues/109). The original Git history
retains the files and their notices. The footprint and rights ledgers record their
exact former identities.

- **Gaia DR3 and EDR3 conversion examples.** The 23 files in the old Gaia source
  directories have no established file-specific grant in this tree. No shipping
  catalog uses them. The [default-star pipeline](default-star-inputs.md) and its
  pinned source data build the installed catalogs. Optional Hipparcos uses the
  [separate consent and conversion flow](optional-hipparcos.md).
- **Qt TCP example.** Jocelyn Serot contributed the seven-file example. Its
  contribution notice gives credit, and the review found no explicit grant for
  the five C++ sources and headers. The app continues to expose the same socket
  interface. The existing Python examples show how to use it without Qt.
- **Unused WCSTools source.** Seven auxiliary C units with unresolved terms and
  one UCAC editor-recovery file are outside the objects linked into the WCS
  library on supported platforms. The WCS makefiles, existing WCSTools notices,
  and exported library symbols are preserved. The editor-recovery file was a
  Vim swap file. It is not part of the catalog reader source.

The ownership and export comparison cover only these retired paths. Remaining
WCSTools sources and their grants are tracked individually in the rights ledger.
