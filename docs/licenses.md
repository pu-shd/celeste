# License review: SkyChart / Cartes du Ciel 4.3-5054 for macOS (arm64)

The [source rights ledger](https://github.com/pu-shd/navceleste/blob/main/docs/provenance/rights-review-ledger.md)
records each grant, substitution and removal for the current distribution. The
review reconciles all 501 REUSE, 62 ScanCode and 133 installed-data findings
with zero remaining in each inventory. The current data manifest covers 1,122
files. The package lock records the provenance for each distribution component.
The Apple Silicon candidate passed strict installed-data validation, 70 legal
file checks, 47 link-map checks, the SPDX SBOM check and all seven automated
native checks. The review covers the six component entries in the packaging
lock. The original audit below describes the earlier SkyChart build.

Review of everything in the distributed “Cartes du Ciel” folder and DMG, built from upstream
commit `b2e4038f` with `patches/0001-…` and `patches/0002-…`. Started 2026-11-08. This is an
engineering review, not legal advice; the items marked **needs rights holder** need answers
from upstream or the original authors before a public release.

How linkage was established: unit search paths in `skychart/Makefile.in` and
`varobs/Makefile.in`, then confirmed by class names present in the shipped (stripped,
smart-linked) `skychart` binary, e.g. `TIpHtml`, `TPSScript`, `TSynEdit`, `TFixRecSort`;
FreeType and Cairo classes are absent and therefore not linked.

## Summary

| Verdict | Items |
| --- | --- |
| Fixable by our packaging | Missing license texts and notices in the app; OpenSSL notice; xplanet corresponding source; libjpeg/libpng/zlib/FreeFont notices; Synapse, Pascal Script, CALCEPH, OpenNGC, libsql notices and credits |
| Decision for us | Distribute `skychart` under **GPL-3.0-or-later** (forced by `u_290.pas`); rebuild OpenSSL and xplanet from pinned source |
| **Needs rights holder** | TurboPower IPro (MPL-1.1); destructor.de XML parser (no-fee clause); getdss (no grant); plan404 (no license); mrecsort and enhedits (no grant); several datasets with undocumented rights |

## Findings

### Licenses of compiled code

| Component | License (evidence) | Where | Status |
| --- | --- | --- | --- |
| SkyChart, varobs, `library/catalog`, downloaddialog, jdcalendar, radec, zoomimage, vo, uDE, cu_smallsat | GPL-2.0-or-later (`skychart/gpl.txt`, unit headers) | skychart, varobs | OK |
| **`skychart/u_290.pas`** (Han Kleijn) | **GPL-3.0-or-later** (header lines 5–11); used by `cu_catalog.pas` | skychart | Whole `skychart` binary must be distributed under GPL-3.0-or-later. Fine: all other GPL code is “or later”. |
| indiclient (5 units), `fu/pu_config_system.pas` | GPL-2.0, “or later” sentence truncated | skychart | Low: report upstream |
| BGRABitmap 11.6.6 | LGPL-3.0 with linking exception (SPDX headers) | skychart, varobs | OK; its `COPYING.modifiedLGPL.txt` is referenced but missing |
| multiframe, uniqueinstance, cu_tz, mtpcpu, lazhelphtml_fix | LGPL-2.0+ with static-linking exception | skychart, varobs | OK |
| Free Pascal RTL, Lazarus LCL, printers, lazcontrols, lazutils | LGPL with static-linking exception (`rtl/COPYING.FPC`, `COPYING.modifiedLGPL.txt`) | statically linked | OK: unmodified, no obligation |
| SynEdit | MPL-1.1 OR GPL-2.0-or-later | skychart | OK (GPL elected) |
| Synapse | BSD-3-Clause (Lukas Gebauer; Pepak) | skychart, varobs | **Notice required in binary distribution** |
| RemObjects Pascal Script | zlib-style + credit clause (`PascalScript/LICENSE.md` §3) | skychart | **Credit line required** (“made using RemObjects Pascal Script”, URL); currently absent |
| libsql (René Tegel) | Modified Artistic License; §9a allows forking to GPL | skychart | Use under GPL via §9a and say so in the notices; Zeos-derived `libmysql.pas` has no license (MySQL path unused on macOS: confirm) |
| CALCEPH (`libcalceph.dylib`) | CeCILL-C OR CeCILL-B OR CeCILL-2.1 | dylib | OK: elect CeCILL-2.1 (GPL-compatible); notice |
| HEALPix (`libchealpix.dylib`) | GPL-2.0-or-later | dylib | OK |
| WCSTools libwcs (`libcdcwcs.dylib`) | LGPL-2.1-or-later (`library/wcs/COPYING`) | dylib | OK; `poly.c` (Bertin) lacks a header |
| **TurboPower IPro** (Lazarus) | **MPL-1.1 only** (`iphtml.pas`); `TIpHtml` linked, used by `pu_detail`, `pu_getdss` | skychart | **Incompatible with the GPL as written.** Likely resolution: MPL-1.1 §6.2 lets recipients use the code under any later MPL version, and MPL-2.0 is GPL-compatible. **Confirm** that path, or obtain an exception from the SkyChart copyright holders. |
| **destructor.de XML parser** | DSL: “You must not charge any fees or royalties for the usage of … source codes or their derivates” (`component/xmlparser/Licence.txt`) | skychart (VO features) | **Restriction beyond the GPL: needs rights holder** (relicense) or replacement |
| **getdss** (`libgetdss.dylib`) | AURA “All Rights Reserved” (`hinv.cpp`, `dodecode.cpp`); Bill Gray's code has no license | dylib | **No redistribution grant: needs rights holder**, or exclude the library (DSS/RealSky CD-ROM extraction, a niche feature) |
| **plan404** (`libplan404.dylib`, Steve Moshier) | No copyright or license statement anywhere in `library/plan404` | dylib | **Needs rights holder** (Moshier's code is widely redistributed, but nothing in the tree grants it) |
| **mrecsort** (Martin Waldenburg) | “Copyright 1997, all rights reserved … FreeWare” | skychart (`TFixRecSort`) | **No grant: needs rights holder** or replacement |
| **enhedits** (Paul Warren part) | No license (TRightEdit part is public domain) | skychart, varobs | **No grant: needs rights holder** or replacement |
| SOFA-derived `sofa_*` routines | SOFA licence not in tree | skychart | Low: trivial routines; check SOFA naming rule |

### Prebuilt binaries shipped from upstream

| Item | Facts | Status |
| --- | --- | --- |
| OpenSSL `libssl.3`/`libcrypto.3` | **OpenSSL 3.4.0** (22 Oct 2024), built 9 Feb 2025, `darwin64-arm64-cc`, min macOS 11; recipe `library/openssl/make_openssl_mac.txt` | License: Apache-2.0, notice only (compatible with GPL-3, not GPL-2, which is another reason for GPL-3). **Security: the 3.4 line reached end of upstream support on 22 Oct 2026**, and 3.4.0 lacks all later 3.4.x fixes. **Recommend building OpenSSL 3.5 LTS (supported to 2030) from a pinned tarball in the build VM.** |
| xplanet | Version string **`svn-r224`**; built from xplanet SVN trunk with MacPorts per `library/xplanet/README-xplanet-mac.txt`; r224 is retrievable from SourceForge | GPL-2.0-or-later, a separate program executed by skychart (aggregate). **Corresponding source: pin xplanet r224** plus the README recipe. **Bug: the binary requires macOS 15** although the app supports macOS 11. **Recommend building it from r224 in the build VM.** |
| libjpeg 9f, libpng 1.6.45, zlib 1.3.1 | Copied from MacPorts, min macOS 11 | IJG credit line required in docs; libpng and zlib notices recommended. zlib could come from macOS instead. |
| FreeMonoBold.ttf | GNU FreeFont, GPL-3.0-or-later with font exception | Covered by the xplanet source; include the notice |

### Data and documentation

| Item | Terms found | Status |
| --- | --- | --- |
| `cat/openngc`, `cat/DSoutlines` | CC-BY-SA-4.0 (OpenNGC, Mattia Verga) | **Attribution, license link, note of conversion; `cat/openngc` ships no notice** |
| `cat/xhip` (default stars) | Gaia DR3 + XHIP/Hipparcos/BSC via CDS (`tools/cat/xhip/src/Readme`) | Credit ESA/Gaia/DPAC and CDS; check ESA's Gaia terms |
| JPL DE440, NAIF SPK, IERS ΔT and leap seconds, USGS GNIS, NGA GNS | US government / IERS | OK; credits recommended |
| Eclipse catalogs | Espenak & Meeus, NASA | Credit “Eclipse Predictions by Fred Espenak, NASA's GSFC” |
| MPC samples | MPC header permits inclusion with attribution | OK (header kept) |
| Themes icons | MIT (Mattia Verga) + LGPL-3.0-or-later (KDE Breeze subset); SVG sources in `tools/data/Themes/src/svg` | Ship both texts; source archive has the SVGs. `LICENSE` file is GPL-3 text (ambiguous) |
| **Earth map, planet and moon textures** (except Jupiter, HST OPAL) | Undocumented origin | **Needs rights holder** (upstream to document sources) |
| **Milky Way** (`cat/milkyway`, `data/milkyway`) | Derived from Mellinger photomosaic, PP3, Mourão's *Uranografia*; no terms | **Needs rights holder** |
| **Rey, Tirion, Astronomy Magazine constellation figures** | Copied from published works; no permission recorded | **Needs rights holder** |
| GCVS-derived varobs data, `united.txt`, LCDB and AAVSO/VSX samples, RealSky plate lists | No terms recorded | Probably acceptable with citation; confirm |
| quicksat | Non-free | Excluded (`install_nonfree` not run) |

### Missing from the current distribution

The “Cartes du Ciel” folder contains **no GPL text and no third-party notices** (only xplanet's
`COPYING` and two dataset readmes). Our separate `LICENSE-NOTICES.txt` asset carries the
upstream license files listed in the lock, but not the Synapse, OpenSSL, Pascal Script, IJG,
CALCEPH, OpenNGC, MPL or CeCILL texts.

## Recommended actions

**We can do now (packaging):**
1. Generate a complete notices file from pinned sources and ship it **inside the DMG**
   (`Cartes du Ciel/LICENSES/`) as well as beside it: GPL-3.0 and GPL-2.0, LGPL-3.0 and
   LGPL-2.1, MPL-1.1 (and MPL-2.0), Apache-2.0 (OpenSSL), BSD-3 (Synapse), CeCILL-2.1,
   CC-BY-SA-4.0 notice for OpenNGC, MIT (themes), plus the credits: Pascal Script, IJG,
   libpng, zlib, destructor.de, libsql (§9a GPL fork), Gaia/CDS, Espenak, MPC, JPL/IERS.
2. State the license of the `skychart` binary as GPL-3.0-or-later in the release notes, the
   README in the DMG, and the release record.
3. Build OpenSSL 3.5 LTS and xplanet r224 (with libjpeg and libpng) from pinned, hashed
   sources in the build VM, replacing upstream's prebuilt tarballs. This resolves xplanet's
   source obligation, the macOS 15 requirement, and the unsupported OpenSSL in one step.
   Their source archives then go into the release's source tarball automatically.
4. Add the source archives of everything shipped (FPC and Lazarus are already in the
   snapshot set; add xplanet, OpenSSL, libjpeg, libpng) to the published source tarball.

**Needs upstream or rights holders (block a public release until answered):**
5. TurboPower IPro: confirm use under MPL-2.0 via MPL-1.1 §6.2 (GPL-compatible), or obtain
   a linking exception from the SkyChart copyright holders.
6. destructor.de XML parser, mrecsort, enhedits: ask upstream to replace them or obtain
   grants; alternatively patch them out (XML parser: VO features; mrecsort: catalog
   sorting).
7. getdss and plan404: obtain written terms (AURA/STScI, Bill Gray, Steve Moshier) through
   upstream, or exclude `libgetdss` (DSS CD-ROM support only). plan404 provides planet
   positions and should not be dropped without a replacement.
8. Datasets with undocumented rights (textures, Milky Way, Rey/Tirion/Astronomy figures):
   ask upstream for sources and permissions; otherwise exclude those files.

Items 5–8 are best raised with Patrick Chevalley in one message, together with offering
`patches/0001-…` and `patches/0002-…`.


## Provisional fork review status, 2026-11-09

The original audit above is retained as history. The catoastro work replaces the
listed ungranted application components and undocumented imagery/figures, builds
native dependencies from pinned source, and supplies complete legal/source/SBOM
outputs. Exact component PR/build evidence is in the progress log and provenance.

OpenSSL and xplanet/image/font component evidence is now approved in the lock.
FPC/Lazarus complete source and original runtime/LCL exceptions are retained;
there is no blanket claim that unmodified dependencies lack source obligations.
BGRABitmap uses its actual published11.6.6 modified-LGPL3 grant, with original BSD2
material kept separately; an unrelated standalone exception text is retired.

The application/global data review remains open. In particular, current ESA
Hipparcos/Tycho terms are non-commercial, and the actual default-star conversion
uses Hipparcos/XHIP inputs. See [the recorded primary catalog evidence](provenance/catalog-license-review.md).
No unrestricted redistribution approval is inferred from credits, hosting, or a
successful private build. Remaining known source/data findings stay visible and
the existing release-clearance gate continues to fail closed.
