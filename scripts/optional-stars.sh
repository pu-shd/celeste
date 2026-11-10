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
test_root="$project_root/build/optional-stars"
mkdir -p "$test_root/units"
binary_root="$test_root"
if [ "$widget" = cocoa ]; then
  binary_root="$test_root/MacOS"
  mkdir -p "$binary_root" "$test_root/Frameworks"
  "$project_root/scripts/copy-openssl.sh" "$test_root/Frameworks"
fi
flags=(-MObjFPC -Sh -O- -Cr -Co -Ci -vewni -l
  "-Fu$project_root/skychart" "-Fu$project_root/skychart/component/synapse"
  "-Fu$NAVCELESTE_LAZARUS/components/lazutils"
  "-Fu$NAVCELESTE_LAZARUS/components/lazutils/lib/$target"
  "-Fu$NAVCELESTE_LAZARUS/packager/units/$target"
  "-FU$test_root/units" "-FE$binary_root")
if [ "$widget" = cocoa ]; then
  flags+=(-k-rpath -k@executable_path/../Frameworks)
fi
"$compiler" "${flags[@]}" tests/data/optional-hipparcos-vectors.pas
run_root=$(mktemp -d "$test_root/run.XXXXXX")
"$binary_root/optional-hipparcos-vectors" "$run_root/parser" > "$test_root/parser-vectors.txt"
grep -Fxq 'PASS: optional Hipparcos parser checks=33' "$test_root/parser-vectors.txt"
[ "$(wc -l < "$test_root/parser-vectors.txt" | tr -d ' ')" = 1 ] || {
  echo "FAILED: unparsed optional parser output" >&2; exit 1;
}
cat "$test_root/parser-vectors.txt"
echo "OK: original-source parser vectors passed without optional NC input data"
