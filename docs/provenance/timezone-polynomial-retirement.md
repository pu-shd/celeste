<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Synapse timezone support and unused WCSTools fitting code

Only Synapse's Free Pascal OS/2 branch used the standalone `tzutil.pas`.
That branch now calls `SysUtils.GetLocalTimeOffset`. The pinned Free Pascal
RTL obtains the bias from OS/2 and accounts for daylight saving when using the
`TZ` environment setting. Free Pascal reports `UTC - local` and Synapse's
network date formatter uses `local - UTC`, so the call reverses the sign.
The original Synapse source notice and contributor credits remain in `synautil.pas`.
[Free Pascal RTL offset](https://www.freepascal.org/daily/doc/rtl/sysutils/getlocaltimeoffset.html)
[Pinned RTL implementation](https://gitlab.com/freepascal.org/fpc/source/-/blob/12e49a77d1c5b801fe8e4a2f77df27aa3dce848b/rtl/os2/sysutils.pp)

The original `polfit.c` credits a textbook-derived fitting routine. Its copy
in `catutil.c` and its sole caller in `imsetwcs.c` also leave corresponding
source. None of those three units was in the macOS, Linux or Windows WCS
object lists. The FITS transform library and its existing polynomial
projection unit `poly.c` continue to provide the routines used by the app.
The rights ledger retains the four retired file identities.
