<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Sun-to-barycenter kernel for user SPKs

The application uses `navceleste-sun-de440s.bsp` when opening user-supplied
SPKs that may use the Sun or solar-system barycenter as their origin. The
de440s source provided by NAIF has a single type 2 segment for the Sun
relative to the barycenter, in ICRF. The generator copies that segment's
Chebyshev coefficients and time bounds verbatim into a new SPK file. It names
NavCeleste as the modifier in the kernel and uses a new filename.
[NAIF kernel distribution and modification terms](https://naif.jpl.nasa.gov/naif/rules.html)
[NAIF DAF format](https://naif.jpl.nasa.gov/pub/naif/toolkit_docs/C/req/daf.html)

The [recipe](../../data/ephemerides/sun-de440s.json) pins the original download,
its SHA-256, the subset and its validity interval. The primary DE441 kernels
remain the defaults for application planetary and lunar calculations. The
older `cdcsun.bsp` archive and its upstream conversion scripts leave the
release source and installer. [NAIF DE440s source](https://naif.jpl.nasa.gov/pub/naif/generic_kernels/spk/planets/de440s.bsp)

An Apple Silicon build of the application's CALCEPH library opened both
kernels and returned bit-identical Sun positions and velocities at five
epochs across their shared interval. The new kernel exposed exactly one
segment. The Linux data installer now invokes the same checksum-verifying
importer as the macOS data installer.

Download the pinned input and run
`python -m tools.data_pipeline.sun_kernel --source /path/to/de440s.bsp`
from the repository root. The script verifies both the input and output hashes.
