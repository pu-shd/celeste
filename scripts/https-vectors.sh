#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
project_root="$PWD"
[ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] && \
  [ "$(/usr/sbin/sysctl -n kern.hv_vmm_present)" = 1 ] || {
    echo "FAILED: HTTPS gate requires the Apple Silicon build VM" >&2; exit 1;
  }
: "${NAVCELESTE_FPC:?pinned compiler is required}"
[ -x "$NAVCELESTE_FPC" ] && [ "$("$NAVCELESTE_FPC" -iV)" = 3.2.3 ] && \
  [ "$("$NAVCELESTE_FPC" -iTP)" = aarch64 ] || {
    echo "FAILED: native pinned FPC 3.2.3 required" >&2; exit 1;
  }
./scripts/https-policy-vectors.sh
test_root="$project_root/build/https"
mkdir -p "$test_root/units" "$test_root/MacOS" "$test_root/Frameworks"
"$project_root/scripts/copy-openssl.sh" "$test_root/Frameworks"
"$NAVCELESTE_FPC" -MObjFPC -Sh -O- -CX -XX -Xs -vewni -l -Xm \
  "-Fu$project_root/skychart" \
  "-Fu$project_root/skychart/component/synapse" \
  "-FU$test_root/units" "-FE$test_root/MacOS" \
  -k-macos_version_min -k11.0 -k-rpath -k@executable_path/../Frameworks \
  tests/https/vectors.pas
"$test_root/MacOS/vectors" tests/https/expected.json "$test_root/native-report.json" /etc/ssl/cert.pem
echo "OK: pinned HTTPS payload and actual OpenSSL runtime verified"
