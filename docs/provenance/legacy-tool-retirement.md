<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Superseded catalog and build tools

The old XHIP converters and embedded cross-identification inputs leave the
corresponding-source tree. The app builds its reviewed Gaia and Bright Star
catalogs from `data/stars` and can import the user's optional Hipparcos tables
through its private catalog installer. The historical survey and conversion
credits stay in `NOTICES.txt`.

Three standalone DSS thumbnail builders leave the tree. The application's
existing online DSS downloader covers direct survey-image selection and
retrieval. The obsolete GeoLite City demonstration endpoint also leaves the
tree. The app's observatory editor includes the reviewed GeoNames sample and
allows explicit city and coordinate selection without a local geolocation
server.

The pinned Lazarus source provides the Pascal Script COM component through
its own package. The legacy patch for older Lazarus trees and its application
instructions leave the source tree. VarObs creates its build output directory
at compile time, so the empty marker also leaves the repository.

The historical MPC 5000-object FTP conversion script is retired. App users
retain the current orbital-element updater, the individual JPL Horizons
lookup, and import of a supplied MPC-format orbit file.
