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
flags+=("-Fu$project_root/skychart/library/catalog")
"$compiler" "${flags[@]}" tests/data/optional-install-vectors.pas
if [ "$widget" = gtk2 ]; then
  xvfb-run -a "$binary_root/optional-install-vectors" "$run_root/private-install" "$project_root/skychart/catgen" "$project_root/data/optional/hipparcos.json" > "$test_root/install-vectors.txt"
else
  "$binary_root/optional-install-vectors" "$run_root/private-install" "$project_root/skychart/catgen" "$project_root/data/optional/hipparcos.json" > "$test_root/install-vectors.txt"
fi
grep -Fxq 'PASS: optional private installation checks=29' "$test_root/install-vectors.txt"
cat "$test_root/install-vectors.txt"
flags+=(-dLCL "-dLCL$widget"
  "-Fu$NAVCELESTE_LAZARUS/lcl/units/$target/$widget"
  "-Fu$project_root/skychart/units/$target-$widget")
while IFS= read -r -d '' directory; do
  flags+=("-Fu$directory")
done < <(find "$NAVCELESTE_LAZARUS" "$project_root/skychart/component" \
  "$project_root/skychart/library/catalog" -type d \
  \( -name "$target" -o -name "$target-$widget" -o -path "*/$target/$widget" \) -print0)
if [ "$widget" = cocoa ]; then
  flags+=(-k-macos_version_min -k11.0 -k-framework -kCocoa -k-weak_framework -kUserNotifications -Xm)
fi
"$compiler" "${flags[@]}" tests/data/optional-terms-vectors.pas
if [ "$widget" = gtk2 ]; then
  xvfb-run -a "$binary_root/optional-terms-vectors" "$project_root/data/optional/hipparcos.json" > "$test_root/terms-vectors.txt"
else
  "$binary_root/optional-terms-vectors" "$project_root/data/optional/hipparcos.json" > "$test_root/terms-vectors.txt"
fi
grep -Fxq 'PASS: optional actual terms widget checks=19' "$test_root/terms-vectors.txt"
cat "$test_root/terms-vectors.txt"
"$compiler" "${flags[@]}" tests/data/optional-frame-vectors.pas
if [ "$widget" = gtk2 ]; then
  xvfb-run -a "$binary_root/optional-frame-vectors" "$project_root/tools" > "$test_root/frame-vectors.txt"
else
  "$binary_root/optional-frame-vectors" "$project_root/tools" > "$test_root/frame-vectors.txt"
fi
grep -Fxq 'PASS: optional actual catalog settings checks=8' "$test_root/frame-vectors.txt"
cat "$test_root/frame-vectors.txt"
# Compile the opt-in VM acceptance driver; it is never executed on NC inputs in CI.
"$compiler" "${flags[@]}" tests/data/optional-original-vectors.pas
"$compiler" "${flags[@]}" tests/data/free-star-old-sample.pas
[ -x "$binary_root/optional-original-vectors" ] || {
  echo "FAILED: original-source native acceptance driver missing" >&2; exit 1;
}
echo "OK: original-source acceptance driver compiled without downloading optional data"
echo "OK: original-source parser, private converter and actual terms widgets passed using owned data"
