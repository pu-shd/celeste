#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
project_root="$PWD"
: "${NAVCELESTE_LAZARUS:?NAVCELESTE_LAZARUS is required}"
: "${NAVCELESTE_FPC:?NAVCELESTE_FPC is required}"
case "$(uname -s)" in
  Linux)
    [ -f /.dockerenv ] && [ "${NAVCELESTE_COMPILE_CONTAINER:-}" = 1 ] && \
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
compiler="$NAVCELESTE_FPC"
[ -x "$compiler" ] && [ "$("$compiler" -iV)" = 3.2.3 ] && \
  [ "$("$compiler" -iTP)" = aarch64 ] || {
    echo "FAILED: pinned native FPC 3.2.3 required" >&2; exit 1;
  }
test_root="$project_root/build/vo-samp"
mkdir -p "$test_root/units" "$test_root/mocksource"
cp skychart/component/vosamp/cu_sampclient.pas "$test_root/mocksource/"
cp tests/vo-samp/stubs/cu_sampserver.pas "$test_root/mocksource/"
flags=(-MObjFPC -Sh -O- -CX -XX -Xs -vewni -l
  "-Fu$test_root/units" "-Fu$test_root/mocksource"
  "-FU$test_root/units" "-FE$test_root")
for directory in \
  "$NAVCELESTE_LAZARUS/lcl/units/$target" \
  "$NAVCELESTE_LAZARUS/lcl/units/$target/$widget" \
  "$NAVCELESTE_LAZARUS/components/lazutils/lib/$target" \
  "$NAVCELESTE_LAZARUS/packager/units/$target" \
  "$project_root/skychart/component/vo/lib/$target-$widget" \
  "$project_root/skychart/component/synapse/lib/$target-$widget"; do
  [ -d "$directory" ] || { echo "FAILED: missing compiled unit directory $directory" >&2; exit 1; }
  flags+=("-Fu$directory")
done
if [ "$widget" = cocoa ]; then
  flags+=(-k-macos_version_min -k11.0 -k-framework -kCocoa -k-weak_framework -kUserNotifications -Xm)
fi
# Compile the real, unchanged client against the explicit transport test double.
# The test unit directory precedes the application package directories.
"$compiler" "${flags[@]}" "$test_root/mocksource/cu_sampserver.pas"
"$compiler" "${flags[@]}" "$test_root/mocksource/cu_sampclient.pas"
"$compiler" "${flags[@]}" tests/vo-samp/download.pas
"$test_root/download" "$project_root/tests/vo-samp/fixtures/vizier-afgl.xml" "$test_root/cache"
"$compiler" "${flags[@]}" tests/vo-samp/xml-events.pas
"$test_root/xml-events"
"$compiler" "${flags[@]}" tests/vo-samp/vectors.pas
if [ "$widget" = gtk2 ]; then
  xvfb-run -a "$test_root/vectors" "$project_root/tests/vo-samp" "$test_root/report.json"
else
  "$test_root/vectors" "$project_root/tests/vo-samp" "$test_root/report.json"
fi
test -s "$test_root/report.json"
echo "OK: current VO/SAMP parser vectors passed; explicit report recorded"
