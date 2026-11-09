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
test_root="$project_root/build/edits"
mkdir -p "$test_root/units" "$test_root/cache"
binary_root="$test_root"
if [ "$widget" = cocoa ]; then
  binary_root="$test_root/MacOS"
  mkdir -p "$binary_root" "$test_root/Frameworks"
  tar -xzf "$project_root/system_integration/MacOSX/data/openssl-mac-arm64.tgz" -C "$test_root/Frameworks"
fi
flags=(-Xm -MObjFPC -Sh -O- -CX -XX -Xs -vewni -l -dLCL "-dLCL$widget"
  "-Fu$test_root/units" "-Fu$project_root/tests/edits"
  "-Fu$CATOASTRO_LAZARUS/lcl/units/$target/$widget"
  "-Fu$CATOASTRO_LAZARUS/ideintf/units/$target/$widget"
  "-Fu$project_root/skychart/units/$target-$widget" "-Fu$project_root/skychart"
  "-Fu$project_root/varobs" "-Fu$project_root/varobs/units/$target-$widget"
  "-FU$test_root/units" "-FE$binary_root")
while IFS= read -r -d '' directory; do
  flags+=("-Fu$directory")
done < <(find "$CATOASTRO_LAZARUS" "$project_root/skychart/component" \
  "$project_root/skychart/library/catalog" -type d \
  \( -name "$target" -o -name "$target-$widget" -o -path "*/$target/$widget" \) -print0)
if [ "$widget" = cocoa ]; then
  flags+=(-k-macos_version_min -k11.0 -k-framework -kCocoa -k-weak_framework -kUserNotifications -k-rpath -k@executable_path/../Frameworks -Xm)
fi
mode="${1:---compare}"
case "$mode" in
  --record-original|--compare) ;;
  *) echo "FAILED: usage: $0 [--record-original|--compare]" >&2; exit 2 ;;
esac
if [ -d skychart/component/enhedits ] && [ ! -d skychart/component/catoedits ]; then
  echo "Original edit units: pinned source hash checks required for recording"
elif [ -d skychart/component/catoedits ] && [ ! -d skychart/component/enhedits ]; then
  [ "$mode" = --compare ] || { echo "FAILED: replacement cannot record original vectors" >&2; exit 1; }
  flags+=(-dCATOASTRO_REPLACEMENT_EDITS)
else
  echo "FAILED: exactly one original/replacement edit package required" >&2; exit 1
fi
flags+=(-Cr -Co -Ci -Sa -gl -Cs8388608)
"$compiler" "${flags[@]}" tests/edits/vectors.pas
if [ -d skychart/component/catoedits ]; then
  .venv/bin/python -m tools.compliance.edit_link_map "$binary_root/vectors.map"
fi
"$compiler" "${flags[@]}" tests/edits/check_report.pas
oracle="$project_root/tests/edits/original-$target.json"
report="$test_root/observed-$target.json"
export CATOASTRO_EDIT_TEST_CONTEXT=isolated
run_probe() {
  probe_status=0
  if [ "$widget" = gtk2 ]; then
    timeout --kill-after=10s 180s xvfb-run -a "$binary_root/vectors" "$project_root/tests/edits/inputs.json" "$project_root/tests/edits/ui-manifest.json" "$project_root" "$1" "$2" "$3" || probe_status=$?
  else
    "$binary_root/vectors" "$project_root/tests/edits/inputs.json" "$project_root/tests/edits/ui-manifest.json" "$project_root" "$1" "$2" "$3" || probe_status=$?
  fi
  if [ "$probe_status" -ne 0 ] || ! "$binary_root/check_report" "$project_root/tests/edits/inputs.json" "$1" "$2" "$3"; then
    if [ -f "$binary_root/vectors.map" ]; then
      echo "CATOASTRO_EDIT_MAP_BEGIN"
      cat "$binary_root/vectors.map"
      echo "CATOASTRO_EDIT_MAP_END"
    fi
    echo "FAILED: complete original/comparison report required" >&2
    exit 1
  fi
}
if [ -f "$oracle" ]; then
  "$binary_root/check_report" "$project_root/tests/edits/inputs.json" "$oracle" "$oracle" --record-original
  sed 's/"completed"[ ]*:[ ]*1695/"completed":1694/' "$oracle" > "$test_root/incomplete.json"
  if cmp -s "$oracle" "$test_root/incomplete.json"; then
    echo "FAILED: incomplete-count negative fixture was not changed" >&2; exit 1
  fi
  if "$binary_root/check_report" "$project_root/tests/edits/inputs.json" "$test_root/incomplete.json" "$oracle" --record-original > "$test_root/incomplete-check.log" 2>&1; then
    echo "FAILED: incomplete original report was accepted" >&2; exit 1
  fi
  echo "PASS: report checker rejects incomplete counts"
fi
run_probe "$report" "$oracle" "$mode"
if [ "$mode" = --record-original ]; then
  # A second fresh process must match every observation before this can become an oracle.
  run_probe "$test_root/repeated-$target.json" "$report" --compare
  if [ -f "$oracle" ]; then
    run_probe "$test_root/frozen-$target.json" "$oracle" --compare
  fi
  echo "CATOASTRO_EDITS_ORACLE_BEGIN $target"
  cat "$report"
  echo "CATOASTRO_EDITS_ORACLE_END $target"
fi
echo "OK: explicit edit probes and every application UI resource completed"
