#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
project_root="$PWD"
: "${CELESTE_LAZARUS:?CELESTE_LAZARUS is required}"
: "${CELESTE_FPC:?CELESTE_FPC is required}"
case "$(uname -s)" in
  Linux)
    [ -f /.dockerenv ] && [ "${CELESTE_COMPILE_CONTAINER:-}" = 1 ] && \
      [ "$(uname -m)" = aarch64 ] || {
        echo "FAILED: isolated Linux AArch64 compile container required" >&2; exit 1;
      }
    target=aarch64-linux
    widget=gtk2
    ;;
  Darwin)
    [ "$(uname -m)" = arm64 ] && \
      [ "$(/usr/sbin/sysctl -n kern.hv_vmm_present)" = 1 ] || {
        echo "FAILED: Apple Silicon build VM required" >&2; exit 1;
      }
    target=aarch64-darwin
    widget=cocoa
    ;;
  *) echo "FAILED: unsupported test platform" >&2; exit 1 ;;
esac
compiler="$CELESTE_FPC"
[ -x "$compiler" ] && [ "$("$compiler" -iV)" = 3.2.3 ] && \
  [ "$("$compiler" -iTP)" = aarch64 ] || {
    echo "FAILED: pinned native FPC 3.2.3 required" >&2; exit 1;
  }
test_root="$project_root/build/ephemeris"
mkdir -p "$test_root/units" "$test_root/cache"
binary_root="$test_root"
if [ "$widget" = cocoa ]; then
  binary_root="$test_root/MacOS"
  mkdir -p "$binary_root" "$test_root/Frameworks"
  "$project_root/scripts/copy-openssl.sh" "$test_root/Frameworks"
fi
flags=(-MObjFPC -Sh -O- -CX -XX -Xs -vewni -l -dLCL "-dLCL$widget"
  "-Fu$test_root/units" "-Fu$project_root/tests/ephemeris"
  "-Fu$CELESTE_LAZARUS/lcl/units/$target/$widget"
  "-Fu$CELESTE_LAZARUS/ideintf/units/$target/$widget"
  "-Fu$project_root/skychart/units/$target-$widget" "-Fu$project_root/skychart"
  "-FU$test_root/units" "-FE$binary_root")
while IFS= read -r -d '' directory; do
  flags+=("-Fu$directory")
done < <(find "$CELESTE_LAZARUS" "$project_root/skychart/component" \
  "$project_root/skychart/library/catalog" -type d \
  \( -name "$target" -o -name "$target-$widget" -o -path "*/$target/$widget" \) -print0)
if [ "$widget" = cocoa ]; then
  flags+=(-k-macos_version_min -k11.0 -k-framework -kCocoa -k-weak_framework -kUserNotifications -k-rpath -k@executable_path/../Frameworks -Xm)
fi
"$compiler" "${flags[@]}" tests/ephemeris/vectors.pas
kernel_folder="$project_root/tools/data/jpleph"
library_folder="$project_root/skychart/library/calceph"
if [ "$widget" = gtk2 ]; then
  xvfb-run -a "$binary_root/vectors" tests/ephemeris/horizons.csv "$kernel_folder" "$library_folder" "$test_root/hash-test"
else
  "$binary_root/vectors" tests/ephemeris/horizons.csv "$kernel_folder" "$library_folder" "$test_root/hash-test"
fi
echo "OK: primary CALCEPH/Horizons states and actual application adapter passed"

"$compiler" "${flags[@]}" tests/ephemeris/fitted_vectors.pas
if [ "$widget" = gtk2 ]; then
  xvfb-run -a "$binary_root/fitted_vectors" tests/ephemeris/wide-horizons.csv "$kernel_folder" "$library_folder" "$test_root/hash-test"
else
  "$binary_root/fitted_vectors" tests/ephemeris/wide-horizons.csv "$kernel_folder" "$library_folder" "$test_root/hash-test"
fi
echo "OK: wide-span fitted model and actual application adapter passed"

# Spacecraft: a Horizons state table written as SPK reads back through CALCEPH.
"$compiler" "${flags[@]}" tests/ephemeris/horizons_spk.pas
if [ "$widget" = gtk2 ]; then calceph_library="$library_folder/libcalceph.so.1"
else calceph_library="$library_folder/libcalceph.dylib"; fi
"$binary_root/horizons_spk" "$calceph_library" "$test_root/horizons-spk" | tee "$test_root/horizons-spk.txt"
grep -Fxq 'PASS: 209 Horizons spacecraft SPK checks' "$test_root/horizons-spk.txt"
echo "OK: Horizons spacecraft tables become SPK files CALCEPH reads"
