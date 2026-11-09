<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# JPL DE441 primary ephemerides (T4.1)

Courtesy NASA/JPL-Caltech. Scientific integration: JPL Solar System Dynamics;
NAIF distribution of DE441. This project is not endorsed by NASA, JPL or Caltech.
Kernel terms: `LICENSES/LicenseRef-NAIF-Kernels.txt` and
https://naif.jpl.nasa.gov/naif/rules.html . The image-use policy is not used as a
grant for numerical kernels. No blanket public-domain claim is made for JPL.

The bundled kernels are independently constructed numeric subsets of the two
NAIF-distributed DE441 SPK files. Their names, internal identities and comment
areas identify the catoastro project as the modifier, as NAIF requires for
modified redistribution. Parent identities and scientific credit remain here
and in committed recipes. No SPICE Toolkit implementation is included.

- Before/through JD 2440432.5: `de441_part-1.bsp`, 1651119104 bytes,
  SHA-256 `13757827f5db41b835a24bbd637488636ce79a8ca754062fed17844f7d5b618e`.
- From JD 2440432.5: `de441_part-2.bsp`, 1656830976 bytes,
  SHA-256 `3abb17dae2d78dd34880377544aacb54892104a0d4462b322cb9f4454d4887f6`.
- Parent URLs, selected range hashes, full output hashes and exact spans are in
  `data/ephemerides/default-de441-{1,2}.json`. Both complete parent downloads were
  hashed before authoring. Build downloads verify each selected range and the
  complete derived output, rather than claiming a full-parent verification from
  ranges. Original coefficient bytes are unchanged. The default covers all of
  1550 through 2650, ending 2651-01-01 TDB.

Regenerate prepared inputs with:
`python -m tools.data_pipeline.fetch_ephemeris --root .` (inside the isolated
compiler container). The packaging repository performs the same operation using
its own reviewed materializer before transferring source/data into the build VM.
The compiler container remains network-isolated during compilation/tests.

The Solar System settings offer an optional streaming download of both complete,
unmodified NAIF parents (3.1 GiB total), for ancient/far-future dates. Each download
is written to a partial file and promoted only after exact SHA-256 verification;
cancellation and failures remove the partial file. The default bundled span has
priority. Each CALCEPH call uses explicit NAIF IDs, ICRF, TDB and km/day; conversion
to AU uses the exact IAU 2012 value 149597870.7 km. Legacy Earth=3, Moon=10,
Sun=11, SSB=12 and EMB=13 identifiers are mapped explicitly. Unsupported nutations
return failure to the existing nutation fallback.

Before changing the application, 520 independent numerical states were recorded
from JPL Horizons (20 requests, 26 epochs across 1550–2650), with request URLs,
parameters, API signatures and raw-response hashes in `tests/ephemeris/horizons.json`.
The local full replies are evidence, not copied into the product. Numerical facts
and their authored arrangement are recorded under CC0; this does not relicense
JPL kernel coefficients. Target IDs 1–9 denote barycenters, 399 Earth and 301 the
Moon. Tests compare geometric ICRF vectors, not the entire apparent-place chart
pipeline. The acceptance threshold remains 0.1 arcsec. Native tests also exercise
the actual `uDE` API, `TPlanet.load_de` and the chart's `TPlanet.Plan` method.

DE440 was evaluated first: planetary differences are tiny, but at 1550 its lunar
position differs from the Horizons DE441 model by 0.3425 arcsec. Using DE441 keeps
the requested tolerance without changing it. Scientific background:
https://ssd.jpl.nasa.gov/planets/eph_export.html . Independent subsetting was
implemented from the DAF/SPK type-2 format:
https://naif.jpl.nasa.gov/pub/naif/toolkit_docs/C/req/spk.html . No plan404 source
was consulted in writing the new numerical tooling or adapter.

T4.1 completed with source PR #9 and c25: all 520 states passed on both
platforms, max 6.08e-11 arcsec, 8848 native assertions; all default kernel hashes
matched. Native automated candidate checks passed. Manual download/UI checks are
still pending owner testing.

## Independently fitted wide-span fallback (T4.2, validation pending)

The fallback is newly fitted from those NAIF DE441 parents, with no plan404
implementation consulted. `tools/data-pipeline/planfit/` documents reproduction;
`data/ephemerides/planfit.json` pins original source identities, crop recipes,
fit settings, arithmetic and final SHA-256. The original NAIF kernel conditions
and producer credit above apply to these derived scientific coefficients.
catoastro contributors performed the subsetting, fitting, quantization and
format conversion; JPL/NAIF did not produce or endorse this modified product.

The independent fitter covers JD 624967.5 through 2817152.5, including complete
astronomical years -3000 through +3000 and boundary margin. Body records use
ICRF axes, TDB dates, km and km/day. Degree-18 polynomials subdivide adaptively;
constant coefficients are binary64 and higher coefficients binary32. A separate
validation grid must stay inside half the stated kilometre budget before a
record is accepted. The canonical `CATOEPH1` format and strict reader/writer
have analytic math, malformed-input and deterministic reproduction tests.

The model has 279457 records and 71542548 bytes. SHA-256:
`b661ff5cedd47e2a3b88d5efcc355f58226d9b6eaa24da2bc8a02f5a64fcb042`.
Both original-parent and byte-preserving cropped-input generation produced this
same hash. Inputs and generated binaries are ignored, not committed.

Before fitting, 2121 geometric ICRF/TDB Horizons states were recorded in 21
requests at 101 epochs, including fixed-seed withheld dates. The serialized
Python model passes every recorded state at 1 arcsec inner / 2 arcsec outer;
maximum 0.049583 arcsec. Maximum recorded velocity-component difference is
3.304e-7 AU/day, with a separate 5e-7 bound in the native test. These are geometric
vectors, not a manual apparent-place acceptance claim.

The new application provider prefers the original primary DE441 span, then the
fitted model outside it. Existing legacy ID and unit conventions are mapped
explicitly; unsupported bodies/ranges fail. Native tests force the fitted reader
at all 2121 states and exercise the actual legacy API, chart provider and backend
selection; the earlier primary 0.1 arcsec gate remains unchanged. Native and
Linux application validation is pending; T4.2 is not accepted yet.
