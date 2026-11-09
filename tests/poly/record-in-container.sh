#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
[[ $(uname -m) == aarch64 ]]
gcc -std=c99 -O2 -I/src/skychart/library/wcs /src/tests/poly/vectors.c /src/skychart/library/wcs/poly.c -lm -o /tmp/poly-vectors
/tmp/poly-vectors
