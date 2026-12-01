<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Short-span DE440 archive retirement

The installer uses the existing reviewed DE441 kernels and long-span fit for
planetary and lunar positions. The older 2000–2050 DE440 binary, its source
archive, and its two obsolete conversion files leave the release tree. The
installer inventories record the former identities. User-supplied compatible
ephemeris files remain available through the existing configuration.
[DE441 primary ephemeris](jpl-ephemerides.md)

The affected historical installer scripts are original Cartes du Ciel
program files. Both match the public program source at revision
`b2e4038f70bdff0cf994846aea39dff2c05a03bc` before the archive removal. Their
complete history identifies original author Patrick Chevalley. His software
grant is GPL version 2 or later. The change records the modification date
and removes the old archive fetches.
[Published original installer sources](https://github.com/pchev/skychart/tree/b2e4038f70bdff0cf994846aea39dff2c05a03bc/tools)
[Publisher's software license](https://www.ap-i.net/skychart/en/documentation/software_license)
