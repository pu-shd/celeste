#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
[ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] && \
  [ "$(/usr/sbin/sysctl -n kern.hv_vmm_present)" = 1 ] || {
    echo "FAILED: source-built renderer requires the Apple Silicon VM" >&2; exit 1;
  }
: "${1:?destination is required}"
: "${NAVCELESTE_XPLANET_LIBDIR:?source-built renderer directory is required}"
for name in xplanet libjpeg.9.dylib libpng16.16.dylib; do
  [ -f "$NAVCELESTE_XPLANET_LIBDIR/$name" ] && [ ! -L "$NAVCELESTE_XPLANET_LIBDIR/$name" ] || {
    echo "FAILED: source-built renderer input missing: $name" >&2; exit 1;
  }
done
install -d -m 755 "$1"
for name in xplanet libjpeg.9.dylib libpng16.16.dylib; do
  install -m 755 "$NAVCELESTE_XPLANET_LIBDIR/$name" "$1/$name"
done
echo "PASS: source-built renderer and image libraries copied"
