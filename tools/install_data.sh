#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
# Modified by catoastro contributors, 2026.
set -euo pipefail
installer="$(cd -- "$(dirname -- "$0")" && pwd)/install_data_darwin.sh"
prefix="${1:-/tmp/skychart}"
if [[ "$prefix" != /* ]]; then
  prefix="$PWD/$prefix"
fi
exec "$installer" "$prefix/share/skychart"
