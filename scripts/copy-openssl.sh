#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
[ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] && \
  [ "$(/usr/sbin/sysctl -n kern.hv_vmm_present)" = 1 ] || {
    echo "FAILED: source-built OpenSSL copying requires the Apple Silicon build VM" >&2; exit 1;
  }
: "${NAVCELESTE_OPENSSL_LIBDIR:?source-built OpenSSL library directory is required}"
[ "$#" -eq 1 ] || { echo "FAILED: usage: $0 destination" >&2; exit 2; }
for name in libcrypto.3.dylib libssl.3.dylib; do
  [ -f "$NAVCELESTE_OPENSSL_LIBDIR/$name" ] || {
    echo "FAILED: compiled OpenSSL library missing: $name" >&2; exit 1;
  }
done
mkdir -p "$1"
for name in libcrypto.3.dylib libssl.3.dylib; do
  install -m 755 "$NAVCELESTE_OPENSSL_LIBDIR/$name" "$1/$name"
done
echo "PASS: both source-built OpenSSL libraries copied" >&2
