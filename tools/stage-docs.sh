#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")" && pwd)
destination=${1:?Specify the application data directory}
install -d -m 755 -- "$destination/doc"
while IFS= read -r relative; do
  install -m 644 -- "$root/$relative" "$destination/$relative"
done < "$root/docs.lst"
