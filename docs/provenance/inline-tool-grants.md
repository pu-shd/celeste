<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Explicit original grants on nine tooling files

Nine source files already contain positive grants and original copyright
notices, but lack SPDX metadata understood by REUSE. They are recorded by
exact original SHA256, license and notice in `inline-tool-grants.json`.
The icon-generation Python script retains Mattia Verga's complete 2019 MIT
grant. Two constellation-conversion Pascal units retain Patrick Chevalley's
2002 GPL version-2-or-later notice. Six SAC/OpenNGC/SH2 image-tool units and
program files retain his 2005 GPL version-2-or-later notices.

Each file receives a sidecar describing that existing grant; no source or
copyright notice is rewritten. Tests verify the original bytes, explicit
copyright and operative permission, and the removal of only the matching
REUSE exception. These licenses govern the tool source. They do not establish
rights on a tool's observational inputs, generated catalog, downloaded image
or external library. In particular, this review does not restore the retired
DSS library, execute a historical image tool or approve its datasets.
