<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Licensed polynomial replacement

Modified by catoastro contributors,2026.

Usage is confirmed: wcsinit.c fits inverse projection polynomials and proj.c
calls their evaluator; the native WCS link map contains the polynomial object.
The bundled2005 Bertin implementation is therefore replaced rather than deleted.

Both new poly.c and poly.h come from AstrOmatic/SCAMP commit
 d064c2fc7abc6cde43915ebf10a2b55c06b36ab3, src/wcs/poly.{c,h}:
https://github.com/astromatic/scamp/tree/d064c2fc7abc6cde43915ebf10a2b55c06b36ab3/src/wcs
Their original headers expressly grant GPL3-or-later, copyright1998-2010
Emmanuel Bertin/IAP/CNRS/UPMC. Complete original expression/notices remain
unmodified below the new import notice. Raw hashes: poly.c7506723acd503fb0f8e7f6b0b651ddd1c023283cf5d1e4fabf0f667d221b64bf;
poly.h af962104fbad51ef3dd2746d05da46eb6aff416049a8ac22c064aa912999ef6b.
The old embedded polynomial type/prototypes in wcslib.h are replaced by inclusion
of the licensed public header. All WCS constants and non-polynomial declarations
remain unchanged. This is a licensed-source import, not a clean-room implementation
or an assertion that the later grant retroactively licenses the old source.

Before replacing code, original C/header and recorder hashes plus462 observed
scalar outputs were frozen in tests/poly/original.json and before.txt. The recorder
uses the actual WCS2-dimensional/one-group API, every inversion degree1..9 and
144-point grids, with NULL weights/extended basis as used by wcsinit. It also
records basis order, shifted seeded polynomials, fitted coefficients and interior
predictions. An independent explicit polynomial checks fit prediction error.

The exact transcript comparison is at nine decimal places; magnitudes below
0.0000000005 print positive zero, and independent prediction error must stay
within0.00000005. Those observation/accuracy rules were frozen with the ORIGINAL
implementation before replacement. The later implementation matches the entire
transcript in isolated Linux ARM64 GCC14.2; no vector or bound was changed to make
it pass. Native macOS VM compilation/comparison remains required. These vectors
cover the application's exercised API/domain, not every unused fitting mode.

scripts/poly-vectors.sh fails on any transcript/count/error/platform mismatch.
It is required in Linux compilation CI and the macOS VM build. The strict map,
FITS/native, numeric-widget and license gates remain intact. Only the resolved
original polynomial source's exact exception is removed; other findings are not
rehased or waived. GPL3 text and Bertin acknowledgement are retained.

## Same-compiler macOS observations

The initial Mac check rejected the GCC fixture at three ninth-decimal prediction
roundings. No precision or error bound was changed. In a fresh boundary-checked
VM, the frozen original source (same recorded source/header/observer hashes) was
compiled first with Apple Clang21.0.0 on macOS27.2, then the licensed source was
compiled with the identical flags/compiler. All462 observations matched
byte-exactly. Original macOS output is frozen separately as before-macos.txt with
macos-original.json; Linux retains its unchanged before.txt. Each platform must
match its own original transcript exactly at the original nine-place precision
and pass the unchanged independent polynomial error bound. There is no runtime
fixture override or fallback. Evidence: T8.4-poly-original-macos-driver.log.

## ScanCode32.5 overlapping notice detections

Actual CI42636187756 rejected both imports with the combined expression
GPL-3.0-or-later AND (GPL-1.0-or-later AND GPL-3.0-or-later AND LGPL-3.0-or-later).
The preserved original author notice explicitly grants GNU GPL version3 or any
later version. It names neither a GNU Lesser grant nor a separate version1 grant.
Primary full source bodies remain byte-exact to the pinned SCAMP commit.

A narrowly scoped interpretation now recognizes only the two exact imported full
file SHA256 values and this exact scanner expression, assigning the explicit
GPL-3.0-or-later grant. The configured compatible-license policy must still allow
that grant. A changed source body, original notice, metadata prefix, path, raw
scanner expression or compatible-license policy is rejected. New regression
tests failed before the fix. No compatible-license allowlist entry, unknown
exception, scanner input, original source notice or byte was changed to silence
the detection. O4 interpretation scope is unchanged and is not used here.
