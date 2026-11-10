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
test_root="$project_root/build/free-stars"
mkdir -p "$test_root/units"
binary_root="$test_root"
if [ "$widget" = cocoa ]; then
  binary_root="$test_root/MacOS"
  mkdir -p "$binary_root" "$test_root/Frameworks"
  "$project_root/scripts/copy-openssl.sh" "$test_root/Frameworks"
fi
flags=(-MObjFPC -Sh -O- -Cr -Co -Ci -vewni -l
  "-Fu$project_root/skychart" "-Fu$project_root/skychart/library/catalog"
  "-Fu$NAVCELESTE_LAZARUS/components/lazutils"
  "-Fu$NAVCELESTE_LAZARUS/components/lazutils/lib/$target"
  "-Fu$NAVCELESTE_LAZARUS/packager/units/$target"
  "-FU$test_root/units" "-FE$binary_root")
"$compiler" "${flags[@]}" tests/data/free-star-reader.pas
"$compiler" "${flags[@]}" tests/data/free-star-lookup.pas
"$compiler" "${flags[@]}" tests/data/free-star-fallback.pas
run_root=$(mktemp -d "$test_root/run.XXXXXX")
input_root="$run_root/input"
python="$project_root/.venv/bin/python"
[ -x "$python" ] || { echo "FAILED: project Python environment required" >&2; exit 1; }
"$python" -m tools.data_pipeline.default_stars prepare --destination "$input_root" \
  --output "$run_root/prepared.json"
for project in gaia bright; do
  if [ "$widget" = gtk2 ]; then
    xvfb-run -a "$project_root/skychart/catgen" "--project=$input_root/$project.prj"
  else
    "$project_root/skychart/catgen" "--project=$input_root/$project.prj"
  fi
done
"$binary_root/free-star-reader" "$input_root/gaia-default" star 2016 G 62723 > "$input_root/gaia-reader.tsv"
"$binary_root/free-star-reader" "$input_root/bright-stars" brgt 2000 V 70 > "$input_root/bright-reader.tsv"
"$binary_root/free-star-lookup" "$input_root/gaia-default" 2853 > "$input_root/lookup.txt"
"$binary_root/free-star-fallback" "$input_root/gaia-default" "$run_root/private-primary" > "$test_root/fallback-vectors.txt"
grep -Fxq 'PASS: private-primary free HR fallback checks=7' "$test_root/fallback-vectors.txt"
cat "$test_root/fallback-vectors.txt"
"$python" -m tools.data_pipeline.default_stars install --destination "$input_root" \
  --output "$test_root/report.json"
# Exercise the actual application catalog component after the checksum gate.
flags+=(-dLCL "-dLCL$widget"
  "-Fu$NAVCELESTE_LAZARUS/lcl/units/$target/$widget"
  "-Fu$NAVCELESTE_LAZARUS/ideintf/units/$target/$widget"
  "-Fu$project_root/skychart/units/$target-$widget")
while IFS= read -r -d '' directory; do
  flags+=("-Fu$directory")
done < <(find "$NAVCELESTE_LAZARUS" "$project_root/skychart/component" \
  "$project_root/skychart/library/catalog" -type d \
  \( -name "$target" -o -name "$target-$widget" -o -path "*/$target/$widget" \) -print0)
if [ "$widget" = cocoa ]; then
  flags+=(-k-macos_version_min -k11.0 -k-framework -kCocoa -k-weak_framework -kUserNotifications -k-rpath -k@executable_path/../Frameworks -Xm)
fi
"$compiler" "${flags[@]}" tests/data/free-star-application.pas
if [ "$widget" = gtk2 ]; then
  xvfb-run -a "$binary_root/free-star-application" "$project_root/tools" "$run_root" > "$test_root/application-vectors.txt"
else
  "$binary_root/free-star-application" "$project_root/tools" "$run_root" > "$test_root/application-vectors.txt"
fi
grep -Fxq 'PASS: 4 free-star configuration vectors' "$test_root/application-vectors.txt"
grep -Fxq 'PASS: 2 complete retained constellation loaders; segments=1395 endpoints=2790 mixed=232' "$test_root/application-vectors.txt"
grep -Fxq 'PASS: actual named-HR application lookup' "$test_root/application-vectors.txt"
[ "$(wc -l < "$test_root/application-vectors.txt" | tr -d ' ')" = 3 ] || {
  echo "FAILED: unparsed application vector output" >&2; exit 1;
}
cat "$test_root/application-vectors.txt"
echo "OK: 62793 native star records, 2853 identifiers and107 generated files verified and installed"
