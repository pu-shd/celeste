#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/startup
compiler="${FPC:-fpc}"
"$compiler" -Fu"$PWD/skychart" -FU"$PWD/build/startup" -FE"$PWD/build/startup" tests/startup/trace_driver.pas
build/startup/trace_driver > build/startup/normal.txt
normal_expected='Startup phase: database initialization
Startup complete
Application exited (code 0)'
printf '%s\n' "$normal_expected" > build/startup/normal-expected.txt
cmp build/startup/normal-expected.txt build/startup/normal.txt
early_rc=0
build/startup/trace_driver early > build/startup/early.txt || early_rc=$?
[ "$early_rc" -eq 17 ] || { echo "FAIL: early exit status $early_rc" >&2; exit 1; }
early_expected='Startup phase: database initialization
Startup stopped before completion at database initialization (code 17)'
printf '%s\n' "$early_expected" > build/startup/early-expected.txt
cmp build/startup/early-expected.txt build/startup/early.txt
echo 'PASS: startup trace normal completion and early Halt(17)'
