#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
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
mkdir -p build/upstream-urls/units
.venv/bin/python -m tools.testing.upstream_urls build/upstream-urls/vectors.pas
"$compiler" -MObjFPC -Sh -O- -Fu./skychart/component/synapse -FUbuild/upstream-urls/units -FEbuild/upstream-urls build/upstream-urls/vectors.pas
./build/upstream-urls/vectors
