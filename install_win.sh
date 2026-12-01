#!/bin/bash
# Modified by catoastro contributors, 2026.
set -euo pipefail

os_target=${1:-win32}
destdir=${2:-/tmp/skychart}
case "$os_target" in
  win32) openssl_suffix= ;;
  win64) openssl_suffix=-x64 ;;
  *) echo "Unsupported Windows target: $os_target" >&2; exit 2 ;;
esac

runtime_dir=${NAVCELESTE_WINDOWS_RUNTIME_DIR:?Set NAVCELESTE_WINDOWS_RUNTIME_DIR to your source-built Windows runtime directory}
runtime_files=(sqlite3.dll "libssl-3$openssl_suffix.dll" "libcrypto-3$openssl_suffix.dll")
for name in "${runtime_files[@]}"; do
  if [[ ! -f "$runtime_dir/$name" ]]; then
    echo "Required Windows runtime file is missing: $runtime_dir/$name" >&2
    exit 1
  fi
done

install -d "$destdir/data/planet"
strip -o "$destdir/skychart.exe" skychart/cdc.exe
strip -o "$destdir/cdcicon.exe" skychart/cdcicon.exe
strip -o "$destdir/catgen.exe" skychart/catgen.exe
strip -o "$destdir/varobs.exe" varobs/varobs.exe
strip -o "$destdir/libcdcwcs.dll" skychart/library/wcs/libcdcwcs.dll
strip -o "$destdir/libchealpix.dll" skychart/library/chealpix/libchealpix.dll
strip -o "$destdir/libcalceph.dll" skychart/library/calceph/libcalceph.dll
for name in "${runtime_files[@]}"; do
  install -m 755 "$runtime_dir/$name" "$destdir/$name"
done
if [[ -f "$runtime_dir/xplanet.exe" ]]; then
  install -m 755 "$runtime_dir/xplanet.exe" "$destdir/data/planet/xplanet.exe"
fi
