#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1
case "${1:---container}" in
  --container)
    mkdir -p build
    chmod 0777 build
    docker-compose build scanner 2>&1 | tee build/scanner-image.log
    docker-compose run --rm scanner
    ;;
  --local)
    [ "$(uname -s)" = Linux ] && [ -f /.dockerenv ] && [ "$(uname -m)" = aarch64 ] || {
      echo "FAILED: ScanCode requires the isolated AArch64 container" >&2; exit 1;
    }
    py="$PWD/.venv/bin/python"
    "$py" -m tools.compliance.scan_policy --allowlist config/compatible-licenses.json \
      --exceptions config/scancode-known-exceptions.json --check-config
    : "${SCANCODE_CACHE:?SCANCODE_CACHE is required}"
    : "${SCANCODE_TEMP:?SCANCODE_TEMP is required}"
    "$py" - <<'PYEOF'
import os
from pathlib import Path
root = (Path.cwd() / "build").resolve()
for name in ("SCANCODE_CACHE", "SCANCODE_TEMP"):
    path = Path(os.environ[name])
    if not path.is_absolute() or not path.resolve().is_relative_to(root):
        raise SystemExit(f"FAILED: {name} must be inside the project build directory")
print("OK: scanner cache and temporary directories validated")
PYEOF
    processes="${NAVCELESTE_SCAN_PROCESSES:-2}"
    case "$processes" in ''|*[!0-9]*) echo "FAILED: invalid process count" >&2; exit 1 ;; esac
    [ "$processes" -ge 1 ] && [ "$processes" -le 8 ] || { echo "FAILED: processes must be 1..8" >&2; exit 1; }
    mkdir -p "$SCANCODE_CACHE" "$SCANCODE_TEMP"
    if [ -z "$(find "$SCANCODE_CACHE" -type f -print -quit)" ]; then
      cp -R /home/scanner/.cache/scancode/. "$SCANCODE_CACHE/"
    fi
    rm -rf build/scancode-input
    mkdir -p build/scancode-input
    cp -R skychart varobs build/scancode-input/
    .venv/bin/scancode --license --copyright --info --strip-root --processes "$processes" \
      --json-pp build/scancode.json build/scancode-input
    set --
    if [ -n "${NAVCELESTE_SCANCODE_BASELINE:-}" ]; then
      set -- --baseline "$NAVCELESTE_SCANCODE_BASELINE"
    fi
    "$py" -m tools.compliance.scan_policy --root "$PWD" --report build/scancode.json \
      --exceptions config/scancode-known-exceptions.json --allowlist config/compatible-licenses.json \
      --output build/scancode-summary.json "$@"
    echo "OK: complete ScanCode report checked; review the explicit exception summary"
    ;;
  *) echo "FAILED: usage: $0 [--container|--local]" >&2; exit 2 ;;
esac
