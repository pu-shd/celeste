<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Reproduce the fitted ephemeris

The project ARM64 compiler Dockerfile installs NumPy 2.3.5 from the hash-locked
project virtual environment and invokes `tools/data-pipeline/planfit/generate.py`
before network isolation. Use `docker-compose build compiler`, then
`docker-compose run --rm compiler` for the complete pinned build and tests.

`data/ephemerides/planfit.json` pins parent recipes, original NAIF source hashes,
body settings, arithmetic algorithm and the expected final model hash. Crop
recipes copy original coefficient records byte for byte. The independent fitter
uses fixed-order Chebyshev arithmetic and binary32 nonconstant coefficients,
subdividing intervals until an independent validation grid meets half the stated
kilometre budget. Input files and generated output stay in ignored build/data
paths; no downloaded application code executes during generation.

The 71,542,548-byte model covers astronomical years -3000 through +3000 with
extra boundary coverage. Its 279,457 records are geometric ICRF positions in km
and derivatives in km/day, with TDB Julian dates. The NAIF kernel conditions,
original producer attribution and catoastro modification statement remain in
`docs/provenance/jpl-ephemerides.md` and `LICENSES/LicenseRef-NAIF-Kernels.txt`.
The recipe's CC0 metadata does not relicense the scientific inputs.
