<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Online-only DSS (T3.1)

The unlicensed getdss library source directory is deleted and no longer built or
installed. The tools/cat/RealSky plate files and their tools/cat.lst / tools/dir.lst
installation entries are also removed. The packaging gate rejects RealSky
directories anywhere in the candidate.
Legacy uninstall cleanup may still remove previously installed getdss files.

The application form keeps its online URL substitution, HTTP downloader,
proxy options, FITS/gzip handling and HTML status view. CD-ROM ABI declarations,
dynamic loading, extraction and plate selection are removed. Picture settings
retain online survey selection and download archive options, without a CD-ROM
toggle or controls. Loading a legacy profile always selects online DSS; obsolete
configuration record fields remain inert compatibility storage.

The library Makefile.in was previously unlicensed generated metadata. Its new
replacement is authored from the functional catalog/native library target list,
for Apple Silicon macOS and the existing Linux catalog compile path, with a new
GPL-3.0-or-later contributor grant. Its frozen unresolved entry is removed, not
rehashed or represented as a grant over old code.

Five packaging regression cases failed before changes; source build/UI tests
and the real DSS form FITS harness were also committed before removal. Exact
VM, CI, map and scan evidence will be linked from [Cartes #13](https://github.com/pu-shd/celeste-archive/issues/73) before merge.

c23 passed all 20 real DSS form checks but the strict native gate detected the
second copy of the plate lists under tools/cat/RealSky. A recorded predecessor
path vector now proves that regenerated install lists remove exactly those
entries and retain every other installation path. Their new GPL-3.0-or-later
notices cover the newly authored factual path-list selection/arrangement; they
do not grant rights over the underlying data, which remain tracked separately.
