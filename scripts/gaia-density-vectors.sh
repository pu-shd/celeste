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
    ;;
  Darwin)
    [ "$(uname -m)" = arm64 ] && \
      [ "$(/usr/sbin/sysctl -n kern.hv_vmm_present)" = 1 ] || {
        echo "FAILED: Apple Silicon build VM required" >&2; exit 1;
      }
    ;;
  *) echo "FAILED: unsupported test platform" >&2; exit 1 ;;
esac
compiler="$NAVCELESTE_FPC"
[ -x "$compiler" ] && [ "$("$compiler" -iV)" = 3.2.3 ] && \
  [ "$("$compiler" -iTP)" = aarch64 ] || {
    echo "FAILED: pinned native FPC 3.2.3 required" >&2; exit 1;
  }
test_root="$project_root/build/gaia-density"
mkdir -p "$test_root/units"
.venv/bin/python -m tools.data_pipeline.gaia_density
read -r expected_records expected_loops < <(.venv/bin/python -c 'import json;from pathlib import Path;r=json.loads(Path("data/gaia-milkyway.json").read_text());print(r["catalog_records"],r["catalog_loops"])')
"$compiler" -B -MObjFPC -Sh -O- -Cr -Co -Ci -Sa -Xm \
  "-Fu$project_root/skychart/library/catalog" \
  "-FU$test_root/units" "-FE$test_root" tests/data/gaia_density_vectors.pas
"$test_root/gaia_density_vectors" "$project_root/tools/cat/milkyway" \
  "$expected_records" "$expected_loops" | tee "$test_root/native-report.txt"
grep -Fxq 'PASS Gaia density catalogs: 2 styles' "$test_root/native-report.txt"
echo "OK: full generated Gaia catalogs read by the application catalog unit"
