<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Online DSS regression vectors

The test calls the actual Tf_getdss form and TDownloadDialog against a loopback
HTTP fixture serving HEAD then GET, checking both requests and URL substitutions and exact raw/gzip FITS output. A new
4x4 synthetic image is generated in the ignored test build directory; it copies
no survey pixels. It also checks that old CD-ROM settings cannot disable online
downloads and that the plate picker is absent.

Format reference: [FITS 4.0, sections 3.3 and 4.4.1](https://fits.gsfc.nasa.gov/standard40/fits_standard40aa-le.pdf).
Six 80-byte cards, space-filled 2880-byte header, sixteen eight-bit pixels (0..15)
and zero-filled data block; total 5760 bytes. These are test inputs, not sky data.
The fixture transport is adapted from the project's newly authored VO HTTP test.
Runs are restricted to the build VM or isolated Linux AArch64 compile container.

On macOS the unshipped test executable uses a MacOS/Frameworks layout with the
same pinned OpenSSL payload as the candidate, matching Synapse initialization.
A missing transport fails explicitly before any modal download UI is invoked.
