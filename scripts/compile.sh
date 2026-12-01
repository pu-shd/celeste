#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:---container}" in
  --container)
    mkdir -p build
    chmod 0777 build
    docker-compose build compiler 2>&1 | tee build/compile-image.log
    docker-compose run --rm compiler
    ;;
  --local)
    [ "$(uname -s)" = Linux ] && [ -f /.dockerenv ] && \
      [ "${NAVCELESTE_COMPILE_CONTAINER:-}" = 1 ] || {
        echo "FAILED: compilation requires the isolated Linux container" >&2; exit 1;
      }
    [ "$(uname -m)" = aarch64 ] || { echo "FAILED: AArch64 container required" >&2; exit 1; }
    [ "$(fpc -iV)" = 3.2.3 ] || { echo "FAILED: locked FPC 3.2.3 required" >&2; exit 1; }
    mkdir -p build/compile
    {
      ./configure fpcbin=/opt/fpc/bin fpc=/opt/fpc/lib/fpc/3.2.3 \
        lazarus=/opt/lazarus prefix=/work/build/stage target=aarch64-linux
      make CPU_TARGET=aarch64 LCL_PLATFORM=gtk2 clean
      mkdir -p skychart/units/aarch64-linux-gtk2 varobs/units/aarch64-linux-gtk2
      make -C skychart/component CPU_TARGET=aarch64 LCL_PLATFORM=gtk2
      make -C skychart/library/calceph CPU_TARGET=aarch64
      ln -sf libcalceph.so.1.1 skychart/library/calceph/libcalceph.so.1
      make -C skychart/library/catalog CPU_TARGET=aarch64 LCL_PLATFORM=gtk2
      make -C skychart cdc catgen CPU_TARGET=aarch64 LCL_PLATFORM=gtk2
      make -C varobs varobs CPU_TARGET=aarch64 LCL_PLATFORM=gtk2
      .venv/bin/python -m tools.compliance.edit_link_map skychart/cdc.map skychart/catgen.map varobs/varobs.map
      for program in cdc varobs catgen; do
        case "$program" in varobs) binary=varobs/varobs ;; *) binary=skychart/$program ;; esac
        test -x "$binary"
        readelf -h "$binary" > "build/compile/$program-elf.txt"
        echo "OK: compiled $binary; ELF evidence recorded"
      done
      .venv/bin/python -m tools.compliance.compile_report \
        --directory build/compile --output build/compile-summary.json
      .venv/bin/python -m tools.testing.leap_seconds
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/free-stars.sh
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/optional-stars.sh
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/vector-math-tests.sh
      ./scripts/poly-vectors.sh
      NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/https-policy-vectors.sh
      NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/branding-vectors.sh
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/branding-overlay-vectors.sh

      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/gaia-density-vectors.sh
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/ephemeris-vectors.sh
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/sort-vectors.sh
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/edit-vectors.sh --compare

      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/about-credit.sh
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/sqlite-vectors.sh
      ./scripts/html-vectors.sh
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/vo-samp-vectors.sh
      NAVCELESTE_LAZARUS=/opt/lazarus NAVCELESTE_FPC=/opt/fpc/bin/fpc ./scripts/dss-vectors.sh
    } 2>&1 | tee build/compile.log
    ;;
  *) echo "FAILED: usage: $0 [--container|--local]" >&2; exit 2 ;;
esac
