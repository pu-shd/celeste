#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
# Modified by catoastro contributors, 2026.
set -euo pipefail
cd "$(dirname "$0")/.."
project_root="$PWD"
flags=(-std=c99 -O2)
case "$(uname -s)" in
  Linux)
    [[ -f /.dockerenv && ${NAVCELESTE_COMPILE_CONTAINER:-} == 1 && $(uname -m) == aarch64 ]] || {
      echo "FAILED: isolated Linux AArch64 compile container required" >&2; exit 1;
    }
    compiler=cc
    expected=tests/poly/before.txt
    ;;
  Darwin)
    [[ $(uname -m) == arm64 && $(/usr/sbin/sysctl -n kern.hv_vmm_present) == 1 ]] || {
      echo "FAILED: Apple Silicon build VM required" >&2; exit 1;
    }
    compiler=/usr/bin/clang
    expected=tests/poly/before-macos.txt
    flags+=(-arch arm64 -mmacosx-version-min=11.0 "-Wl,-map,$project_root/build/poly/vectors.map")
    ;;
  *) echo "FAILED: unsupported polynomial test platform" >&2; exit 1 ;;
esac
mkdir -p build/poly
"$compiler" "${flags[@]}" -Iskychart/library/wcs tests/poly/vectors.c   skychart/library/wcs/poly.c -lm -o build/poly/vectors
build/poly/vectors > build/poly/observed.txt
cmp "$expected" build/poly/observed.txt
grep -Fxq "PASS: polynomial degrees 1..9; 462 recorded scalar observations" build/poly/observed.txt
tail -n 1 build/poly/observed.txt
echo "PASS: licensed polynomial replacement matches all frozen observations"
