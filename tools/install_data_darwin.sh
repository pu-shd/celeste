#!/usr/bin/env bash
# Modified by catoastro contributors, 2026.
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
: "${1:?installation prefix is required}"
[ -x .venv/bin/python ] || { echo "FAILED: project Python environment missing" >&2; exit 1; }
.venv/bin/python -m tools.data_pipeline.import_data --destination "$1"
