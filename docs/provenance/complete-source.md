# Complete corresponding-source preparation (T13.3)

Modified by catoastro contributors, 2026.

Preparation now fetches the FPC source at the immutable commit in
`toolchain.lock.json`, verifies its three original license files, and includes
its unmodified Git snapshot alongside the fork and Lazarus snapshots. As in VM
provisioning, a moving maintenance branch does not replace the pinned commit.
Source is archived as data and is never executed in the operator account.

Every source bundle includes `SOURCE-MANIFEST.json` with the SHA-256 of every
nested source archive. The independent archive checker rejects duplicate outer
members, unexpected paths, missing components, changed archive bytes and missing
required source files. Required components are the fork, Lazarus, FPC, OpenSSL,
xplanet, IJG JPEG and libpng. The complete fork snapshot includes data pipelines,
the installation provenance and input manifests; the packaging snapshot includes
the build recipes and both lock files. Original archive bytes are retained.

The `prepared` stage produces and validates the source bundle and draft notices,
without completing any manual-test, signing, notarization or verification stage.
The final verification path repeats the same source-bundle checks. W13 notice
and SBOM work remains separate; this task does not approve unresolved licenses.

Tests recorded the previous acceptance of an omitted compiler and duplicate
members before changing production code. Additional tests cover omitted pipeline
files, valid complete archives and retention of the pinned compiler during
preparation. All local checks pass with an explicit non-skipped test count.
