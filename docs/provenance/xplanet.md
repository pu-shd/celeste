<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Source-built planet renderer (T11.2)

The old arm64 xplanet archive is removed. The macOS installer requires renderer
and image libraries produced in the Apple Silicon build VM, without a fallback.
Original source notices remain unchanged. No source from these dependencies is
executed in the operator account.

- Xplanet: official SourceForge SVN revision224, immutable base URL
  https://svn.code.sf.net/p/xplanet/code/!svn/bc/224/trunk/ . Original project
  GPL-2.0-or-later notices and COPYING are retained. The committed recipe records
  each of233 input paths, sizes and SHA256s. Build sources and auxiliary configure
  inputs are byte-preserved; unused Windows and sample-image/font trees are not
  needed by the headless build and are excluded. The original rgb.txt is retained.
  Snapshot file modes are normalized to0644 and times/owners to zero; the
  configure script is invoked explicitly through the guest shell. The deterministic
  uncompressed source tar SHA256 is
  `61ed184b9392a56e4c66d8ab7e852d49368d0aab4bf98c815be954ce411f4701`.
  This is a documented reconstruction of pinned SVN bytes, not a claimed upstream
  release tarball. All build inputs are included in corresponding source material.
- IJG JPEG9f: https://www.ijg.org/files/jpegsrc.v9f.tar.gz ,1,081,470bytes,
  SHA256 `04705c110cb2469caa79fb71fba3d7bf834914706e9641a4589485c1f832565b`.
  Original IJG terms/credit are in the release README.
- libpng1.6.59: official SourceForge libpng16 release tarball,1,589,315bytes,
  SHA256 `86a3e4b501f7f50e392c4e456ea158893e9a595b1c63eb88c7bb9f6cf8772dad`,
  independently checked against https://www.libpng.org/pub/png/libpng.html .
  Original libpng2.0 terms are retained. PNG links macOS's system zlib; no bundled
  zlib is built or installed.

The native recipe builds and self-tests each image library, links relocatable
shared libraries with macOS11 minimum directly (without post-link mutation), and
builds the renderer with X11/Aqua/screensavers/freetype/pango/GIF/TIFF/SPICE disabled.
The linker emits a separate mandatory map for each shipped native image library
and the renderer. Runtime metadata and installed-byte checks fail closed.

Automated VM render tests require textured Earth PNG/JPEG and Moon PNG output,
128x128 dimensions and more than16decoded colours. Both encoder paths must work.
These are build acceptance checks, not the owner's interactive candidate tests.
VM render reports and previews are retained outside the installed application.
Actual VM/CI evidence remains pending; source preparation alone is not acceptance.

Data effects: old bundle README is removed. COPYING and rgb.txt are byte-identical
between the original archive and SVN source, so existing unresolved-data hashes
are preserved. Their source identities now name individually pinned SVN members.
The application's existing299,136byte FreeMonoBold.ttf is preserved unchanged;
the unrelated old175,016byte SVN font is not imported or shipped. Remaining data
rights and installed notice completion remain W10/T13 work, not asserted here.

## Modern GNU build helpers

The first native candidate c57 built/self-tested the image libraries but stopped
in configure: r224's config.guess/config.sub date from 2003 and could not identify
Apple Silicon. The original r224 export is retained unchanged. The build now uses
both unmodified helpers from the official GNU Autoconf 2.72 tarball, separately
pinned and retained in corresponding source:
https://ftp.gnu.org/gnu/autoconf/autoconf-2.72.tar.xz
(1,389,680 bytes; SHA-256
`ba885c1319578d6c94d46e9b0dceb4014caafe2490e437a0dbca3f270a223f5a`).
Their original GNU GPL-3.0-or-later notices and configure-distribution exception
remain intact. Autoconf itself is not installed or run. This updates build-system
identification; actual arm64/macOS 11/library/map/render gates remain mandatory.

CI support-download fixes retain the exact original shellcheck-py package hashes
and native binary hash. Generated pending-data baselines live in the mounted
build output and remain subject to the same shrink-only data gate. These changes
affect CI tooling, not application algorithms or shipped dataset bytes.

## Guest build and evidence corrections

The deterministic SVN export stores original bytes with normalized0644modes.
The guest restores0755for install-sh, missing, depcomp and the two GNU platform
helpers before configure; automatic dependency tracking stays enabled.
Renderer probes use supported per-body -config files with explicit map=paths,
not an unsupported -map command-line option. c60 produced Earth PNG/JPEG and
Moon PNG previews, passed all native metadata checks and the automated candidate
launch/crash checks, and preserved installed native-library SHA256 values.

The complete link-map gate then rejected JPEG9f's original libjpeg.map, which is
a GNU version-script input, not linker output. The packaging recipe preserves
that exact file as libjpeg.exports in the guest build directory and updates both
Makefile.am/Makefile.in references, with original-input hash and reference-count
checks. The original upstream tarball remains unchanged in corresponding source.
The strict linker parser, complete collection and eleven required output maps
are unchanged. A new full VM candidate must pass all map/render/native gates
before acceptance. These probes are automated build tests; owner manual tests
and all signing/notary/verify/publish stages remain unrun.
