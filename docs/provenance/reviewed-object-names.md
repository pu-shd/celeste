<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Standard star names and OpenNGC common names

The IAU Working Group on Star Names identifies its standardized names as
public-domain scientific standards. NavCeleste selects 487 names with an
explicit Bright Star Catalogue number from the November 30, 2026 catalog.
The default list includes the 469 that resolve in the free star catalog's
approved identifier index. The snapshot includes names and identifiers.
[IAU catalog and reuse terms](https://exopla.net/star-names/modern-iau-star-names/)

The default deep-sky lookup table selects 157 common names and their
coordinates from the reviewed OpenNGC source. It preserves OpenNGC's
CC BY-SA 4.0 license and Mattia Verga's credit. The output includes the
Andromeda Galaxy and Orion Nebula. A label shared by more than one object
includes the catalog identifier. [OpenNGC licence and original sources](openngc.md)

The five legacy translated name tables leave the installer and source. The
application's existing fallback uses the standard name tables. It can still
read a locally provided translation. Regenerate both default tables from the
repository root with `python -m tools.data_pipeline.common_names`.
