#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
project_root="$PWD"
: "${CATOASTRO_LAZARUS:?CATOASTRO_LAZARUS is required}"
: "${CATOASTRO_FPC:?CATOASTRO_FPC is required}"
case "$(uname -s)" in
  Linux)
    [ -f /.dockerenv ] && [ "${CATOASTRO_COMPILE_CONTAINER:-}" = 1 ] && \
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
compiler="$CATOASTRO_FPC"
[ -x "$compiler" ] && [ "$("$compiler" -iV)" = 3.2.3 ] && \
  [ "$("$compiler" -iTP)" = aarch64 ] || {
    echo "FAILED: pinned native FPC 3.2.3 required" >&2; exit 1;
  }
test_root="$project_root/build/sort"
mkdir -p "$test_root/units" "$test_root/cache"
binary_root="$test_root"
if [ "$widget" = cocoa ]; then
  binary_root="$test_root/MacOS"
  mkdir -p "$binary_root" "$test_root/Frameworks"
  tar -xzf "$project_root/system_integration/MacOSX/data/openssl-mac-arm64.tgz" -C "$test_root/Frameworks"
fi
flags=(-MObjFPC -Sh -O- -CX -XX -Xs -vewni -l -dLCL "-dLCL$widget"
  "-Fu$test_root/units" "-Fu$project_root/tests/sort"
  "-Fu$CATOASTRO_LAZARUS/lcl/units/$target/$widget"
  "-Fu$CATOASTRO_LAZARUS/ideintf/units/$target/$widget"
  "-Fu$project_root/skychart/units/$target-$widget" "-Fu$project_root/skychart"
  "-FU$test_root/units" "-FE$binary_root")
while IFS= read -r -d '' directory; do
  flags+=("-Fu$directory")
done < <(find "$CATOASTRO_LAZARUS" "$project_root/skychart/component" \
  "$project_root/skychart/library/catalog" -type d \
  \( -name "$target" -o -name "$target-$widget" -o -path "*/$target/$widget" \) -print0)
if [ "$widget" = cocoa ]; then
  flags+=(-k-macos_version_min -k11.0 -k-framework -kCocoa -k-weak_framework -kUserNotifications -k-rpath -k@executable_path/../Frameworks -Xm)
fi
mkdir -p "$test_root/helpers"
"$compiler" -B -MObjFPC -Sh -Cr -Co -Ci -Sa \
  "-Fu$project_root/skychart/component/recordsort" \
  "-FU$test_root/helpers" "-FE$test_root/helpers" tests/sort/cleanroom/compare_tests.pas
"$test_root/helpers/compare_tests" | tee "$test_root/helper-report.txt"
grep -Fxq 'PASS comparison suite: 9 checks' "$test_root/helper-report.txt"
"$compiler" -B -MObjFPC -Sh -Cr -Co -Ci -Sa \
  "-FU$test_root/helpers" "-FE$test_root/helpers" tests/sort/cleanroom/diagnostic_tests.pas
"$test_root/helpers/diagnostic_tests" | tee "$test_root/diagnostic-report.txt"
grep -Fxq 'PASS catalog diagnostic suite: 9 checks' "$test_root/diagnostic-report.txt"
"$compiler" -B -MObjFPC -Sh -Cr -Co -Ci -Sa \
  "-Fu$project_root/skychart/component/recordsort" \
  "-FU$test_root/helpers" "-FE$test_root/helpers" tests/sort/cleanroom/external_sort_tests.pas
"$test_root/helpers/external_sort_tests" "$test_root/helpers" | tee "$test_root/external-report.txt"
grep -Fxq 'PASS external sort suite: 10 checks' "$test_root/external-report.txt"
if [ "$widget" = gtk2 ]; then
  "$project_root/.venv/bin/python" tests/sort/cleanroom/run_suite.py
fi
"$compiler" "${flags[@]}" tests/sort/record_vectors.pas
run_parent=$(mktemp -d "$test_root/run.XXXXXX")
# Public synthetic fixture evidence must be traversable by the host CI artifact uploader.
chmod 0755 "$run_parent"
if [ "$widget" = gtk2 ]; then
  xvfb-run -a "$binary_root/record_vectors" "$project_root/skychart/catgen" "$run_parent/captures" "$project_root/tests/sort/recorded-vectors.json"
else
  "$binary_root/record_vectors" "$project_root/skychart/catgen" "$run_parent/captures" "$project_root/tests/sort/recorded-vectors.json"
fi
echo "OK: actual catgen F1-F5 file vectors captured twice and checked"
