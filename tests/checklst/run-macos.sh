#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/../.."
[[ $(uname -s) == Darwin && $(uname -m) == arm64 && $(/usr/sbin/sysctl -n kern.hv_vmm_present) == 1 ]]
: "${NAVCELESTE_LAZARUS:?}"
compiler=/Users/cartes/toolchain/fpc/bin/fpc
[[ $("$compiler" -iV) == 3.2.3 ]]
mkdir -p build/checklst/units
flags=(-MObjFPC -Sh -O- -dLCL -dLCLcocoa -Cr -Co -Ci -Sa -gl -Cs8388608
  "-Fu${CATOASTRO_CHECKLST_UNIT_DIR:-skychart}" "-Fu$NAVCELESTE_LAZARUS/components/PascalScript/Source"
  "-FUbuild/checklst/units" "-FEbuild/checklst"
  -k-macos_version_min -k11.0 -k-framework -kCocoa
  -k-weak_framework -kUserNotifications -Xm)
while IFS= read -r -d '' directory; do flags+=("-Fu$directory"); done < <(
  find "$NAVCELESTE_LAZARUS" -type d     \( -name aarch64-darwin -o -name aarch64-darwin-cocoa -o -path '*/aarch64-darwin/cocoa' \) -print0
)
"$compiler" "${flags[@]}" tests/checklst/vectors.pas
build/checklst/vectors > build/checklst/original-1.txt 2> build/checklst/diagnostics-1.txt
build/checklst/vectors > build/checklst/original-2.txt 2> build/checklst/diagnostics-2.txt
cmp build/checklst/original-1.txt build/checklst/original-2.txt
grep -Fxq 'COMPLETE checklst cases=100' build/checklst/original-1.txt
[[ $(grep -c '^CASE ' build/checklst/original-1.txt) == 100 ]]
echo 'PASS: 100 original CheckLst observations repeated exactly in two processes'

"$compiler" "${flags[@]}" tests/checklst/bindings.pas
build/checklst/bindings > build/checklst/bindings-1.txt 2> build/checklst/bindings-diagnostics-1.txt
build/checklst/bindings > build/checklst/bindings-2.txt 2> build/checklst/bindings-diagnostics-2.txt
cmp build/checklst/bindings-1.txt build/checklst/bindings-2.txt
grep -Fxq 'COMPLETE native-bindings modes=2' build/checklst/bindings-1.txt
echo 'PASS: native property/method/event binding assertions in both handle states'
echo 'LIMITATION: pinned Pascal Script cannot call native functions on arm64; script results are recorded separately'

if [[ ${CATOASTRO_RECORD_CHECKLST:-0} != 1 ]]; then
  cmp tests/checklst/before-script.txt build/checklst/original-1.txt
  cmp tests/checklst/before-bindings.txt build/checklst/bindings-1.txt
  echo 'PASS: original adapter compatibility fixtures match exactly'
fi
