<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Independent vector and matrix helpers

T8.3 removes the former helper bodies from u_projection and skylibcat. Their
callers use descriptive neutral names. Both consumers compile the new
cdc_vector_math.inc, written from Euclidean coordinate definitions rather than
transliterating the removed routines. Public array layouts remain one-based.

The definitions are dot and cross products, component sums/differences/scaling,
row-column matrix multiplication, transposition, spherical coordinates and
passive rotations of axes. X/Y/Z turns pre-multiply the current matrix. Inputs
are passed by value, so callers may alias outputs. Hypot computes lengths without
avoidable overflow; the zero vector has zero direction and spherical angles.

Known integer-vector/matrix products, basis quarter-turns, 3-4-12 normalization,
zero/pole cases and in-place operations were recorded before replacement code.
The checked Pascal harness tests those cases and composite orthogonality.

References consulted are mathematical and published astronomical parameters:
- [Hilton and Hohenkerk (2004), DOI 10.1051/0004-6361:20031552](https://www.aanda.org/articles/aa/pdf/2004/02/aa3851.pdf),
  Table 1 and the associated IAU 2000 bias parameters: longitude -41.775 mas,
  obliquity -6.8192 mas, right ascension -14.6 mas. Values are converted to radians.
- [IERS Conventions, chapter 5](https://iers-conventions.obspm.fr/content/chapter5/icc5.pdf),
  coordinate-system and rotation conventions.

No astronomical precession/nutation series or refraction algorithm is replaced
by this task. Original copyright notices elsewhere remain intact. The obsolete
u_projection ScanCode exception is removed, not rehashed; any remaining detector
finding must still pass the unchanged compatibility gate before acceptance.

Native runtime and link-map evidence is pending and must be recorded in issue #26
and the packaging progress log. No manual-test success is claimed.
