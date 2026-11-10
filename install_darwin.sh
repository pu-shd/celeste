#!/bin/bash
# Modified by catoastro contributors, 2026.
# SPDX-License-Identifier: GPL-2.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail

destdir=${1:?installation prefix is required}

if [ -z "$destdir" ]; then
   export destdir=/tmp/skychart
fi

echo Install skychart to $destdir

install -d -m 755 $destdir
install -d -m 755 $destdir/skychart.app
install -d -m 755 $destdir/skychart.app/Contents
install -d -m 755 $destdir/skychart.app/Contents/MacOS
install -d -m 755 $destdir/skychart.app/Contents/Resources
install -d -m 755 $destdir/skychart.app/Contents/Frameworks
install -v -m 644 system_integration/MacOSX/pkg/skychart.app/Contents/Info.plist $destdir/skychart.app/Contents/
install -v -m 644 system_integration/MacOSX/pkg/skychart.app/Contents/PkgInfo $destdir/skychart.app/Contents/
install -v -m 755 -s skychart/cdc  $destdir/skychart.app/Contents/MacOS/skychart
install -v -m 644 system_integration/MacOSX/pkg/skychart.app/Contents/Resources/README.rtf $destdir/skychart.app/Contents/Resources/
install -v -m 644 system_integration/MacOSX/pkg/skychart.app/Contents/Resources/cdcIcon2.icns $destdir/skychart.app/Contents/Resources/
./scripts/copy-openssl.sh "$destdir/skychart.app/Contents/Frameworks"
install -d -m 755 $destdir/varobs.app
install -d -m 755 $destdir/varobs.app/Contents
install -d -m 755 $destdir/varobs.app/Contents/MacOS
install -d -m 755 $destdir/varobs.app/Contents/Resources
install -v -m 644 system_integration/MacOSX/pkg/varobs.app/Contents/Info.plist $destdir/varobs.app/Contents/
install -v -m 644 system_integration/MacOSX/pkg/varobs.app/Contents/PkgInfo $destdir/varobs.app/Contents/
install -v -m 755 -s varobs/varobs  $destdir/varobs.app/Contents/MacOS/varobs
install -v -m 644 system_integration/MacOSX/pkg/varobs.app/Contents/Resources/README.rtf $destdir/varobs.app/Contents/Resources/
install -v -m 644 system_integration/MacOSX/pkg/varobs.app/Contents/Resources/varobs.icns $destdir/varobs.app/Contents/Resources/

install -v -m 755 skychart/library/wcs/libcdcwcs.dylib  $destdir/libcdcwcs.dylib
install -v -m 755 skychart/library/chealpix/libchealpix.dylib  $destdir/libchealpix.dylib
install -v -m 755 skychart/library/calceph/libcalceph.dylib  $destdir/libcalceph.dylib

install -d -m 755 $destdir/data
install -d -m 755 $destdir/data/planet
./scripts/copy-xplanet.sh "$destdir/data/planet"


# Product-only translation overlays; upstream PO files remain unchanged.
install -d -m 755 "$destdir/branding"
install -m 644 branding/po/*.po "$destdir/branding/"

# Quoted optional data terms are declarative metadata, separate from GPL code.
install -d -m 755 "$destdir/metadata"
install -m 644 data/optional/hipparcos.json "$destdir/metadata/optional-hipparcos.json"
