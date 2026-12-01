<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# WCS adapter grant and unused image filters

Patrick Chevalley's `cdcwcs.c` adapter matches the file in his libpasastro
commit `354373706f01e7c88607b95ba731e235778b67e8` byte for byte before the
added notice. The published package copyright file identifies him and
declares GPL version 2 or later. The adapter credits code from `sky2xy.c`.
The original WCSTools 3.9.7 release includes `sky2xy.c`, by Jessica Mink,
with its own GPL version 2 or later grant and Smithsonian Astrophysical
Observatory copyright notice. Both sources support the SPDX declaration on
the unchanged adapter body. [Original adapter](https://github.com/pchev/libpasastro/blob/354373706f01e7c88607b95ba731e235778b67e8/wcs/cdcwcs.c)
[Original package copyright](https://github.com/pchev/libpasastro/blob/354373706f01e7c88607b95ba731e235778b67e8/copyright)
[Archived original WCSTools release](https://distfiles-origin.macports.org/wcstools/wcstools-3.9.7.tar.gz)

| Evidence | SHA-256 |
| --- | --- |
| Adapter before the added notice | `2af4d0c04fc15b1b3640b3b5bf08936a803b1b381db879a6d297791a188d2e77` |
| libpasastro package copyright | `40939a28cef569018e6032ac38646e703b1041a437090b10ebac567f89e3b200` |
| WCSTools archive | `525f6970eb818f822db75c1526b3122b1af078affa572dce303de37df5c7b088` |
| `sky2xy.c` from that archive | `a2794159336aa4065444cb90ac4ccd7517a24987e7ab16f949e2b643be5a1579` |

The fork retires `imutil.c` and its 35 unused image-filter helper exports.
The chart's FITS initialization, coordinate conversion and release use the
WCS adapter and projection objects. Those entry points remain in the build.
