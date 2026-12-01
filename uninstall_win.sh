#!/bin/bash
# Modified by catoastro contributors, 2026.
set -euo pipefail

destdir=${1:-/tmp/skychart}
rm -fv -- "$destdir"/{skychart.exe,cdcicon.exe,catgen.exe,varobs.exe,varobs_lpv_bulletin.exe}
rm -fv -- "$destdir"/{libcdcwcs.dll,libchealpix.dll,libcalceph.dll,sqlite3.dll}
rm -fv -- "$destdir"/{libssl-3.dll,libcrypto-3.dll,libssl-3-x64.dll,libcrypto-3-x64.dll}
rm -fv -- "$destdir"/{libgetdss.dll,libFPlanetRender.dll,zlib1.dll,data/planet/xplanet.exe}
