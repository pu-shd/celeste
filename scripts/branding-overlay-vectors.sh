#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
set -euo pipefail
cd "$(dirname "$0")/.."
case "$(uname -s)" in
  Darwin) [ "$(uname -m)" = arm64 ] && [ "$(/usr/sbin/sysctl -n kern.hv_vmm_present)" = 1 ] ;;
  Linux) [ -f /.dockerenv ] && [ "${NAVCELESTE_COMPILE_CONTAINER:-}" = 1 ] && [ "$(uname -m)" = aarch64 ] ;;
  *) echo "FAILED: isolated Apple Silicon VM or ARM64 container required" >&2; exit 1 ;;
esac || { echo "FAILED: isolated native platform required" >&2; exit 1; }
compiler="${NAVCELESTE_FPC:-${FPC:-fpc}}"
[ "$("$compiler" -iV)" = 3.2.3 ] && [ "$("$compiler" -iTP)" = aarch64 ] || {
  echo "FAILED: pinned FPC3.2.3 ARM64 required" >&2; exit 1;
}
: "${NAVCELESTE_LAZARUS:?NAVCELESTE_LAZARUS is required}"
case "$(uname -s)" in Darwin) target=aarch64-darwin ;; Linux) target=aarch64-linux ;; esac
mkdir -p build/branding-overlay/units
"$compiler" -MObjFPC -Sh -O- -Xm -Fu./skychart \
  "-Fu$NAVCELESTE_LAZARUS/components/lazutils/lib/$target" \
  -FUbuild/branding-overlay/units -FEbuild/branding-overlay tests/branding-overlay/vectors.pas
./build/branding-overlay/vectors "$PWD/branding/po" "$PWD/tests/branding-overlay/baseline.po"
