#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:---container}" in
  --container)
    mkdir -p build
    chmod 0777 build
    docker-compose build compiler
    docker-compose run --rm compiler
    ;;
  --local)
    [ "$(uname -s)" = Linux ] && [ -f /.dockerenv ] && \
      [ "${CATOASTRO_COMPILE_CONTAINER:-}" = 1 ] || {
        echo "FAILED: compilation requires the isolated Linux container" >&2; exit 1;
      }
    [ "$(uname -m)" = aarch64 ] || { echo "FAILED: AArch64 container required" >&2; exit 1; }
    [ "$(fpc -iV)" = 3.2.3 ] || { echo "FAILED: locked FPC 3.2.3 required" >&2; exit 1; }
    jobs="${CATOASTRO_COMPILE_JOBS:-2}"
    case "$jobs" in ''|*[!0-9]*) echo "FAILED: invalid compile job count" >&2; exit 1 ;; esac
    [ "$jobs" -ge 1 ] && [ "$jobs" -le 16 ] || { echo "FAILED: jobs must be 1..16" >&2; exit 1; }
    mkdir -p build/compile
    {
      ./configure fpcbin=/opt/fpc/bin fpc=/opt/fpc/lib/fpc/3.2.3 \
        lazarus=/opt/lazarus prefix=/work/build/stage target=aarch64-linux
      make CPU_TARGET=aarch64 LCL_PLATFORM=nogui clean
      make -j"$jobs" -C skychart/component CPU_TARGET=aarch64 LCL_PLATFORM=nogui
      make -j"$jobs" -C skychart/library/catalog CPU_TARGET=aarch64 LCL_PLATFORM=nogui
      make -j"$jobs" -C skychart cdc catgen CPU_TARGET=aarch64 LCL_PLATFORM=nogui
      make -j"$jobs" -C varobs varobs CPU_TARGET=aarch64 LCL_PLATFORM=nogui
      for program in cdc varobs catgen; do
        case "$program" in varobs) binary=varobs/varobs ;; *) binary=skychart/$program ;; esac
        test -x "$binary"
        readelf -h "$binary" > "build/compile/$program-elf.txt"
        echo "OK: compiled $binary; ELF evidence recorded"
      done
      .venv/bin/python -m tools.compliance.compile_report \
        --directory build/compile --output build/compile-summary.json
    } 2>&1 | tee build/compile.log
    ;;
  *) echo "FAILED: usage: $0 [--container|--local]" >&2; exit 2 ;;
esac
