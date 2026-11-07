#!/usr/bin/env bash
# Shared helpers for Cartes scripts. Sourced by the other scripts; not executable alone.
# Compatible with macOS /bin/bash 3.2 and safe to invoke from zsh.

set -euo pipefail

CARTES_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export CARTES_ROOT

die() { printf 'FAILED: %s\n' "$*" >&2; exit 1; }

# Load KEY=VALUE lines from an env file without executing it. Values already set in the
# environment take precedence. Only CARTES_* keys are accepted.
load_env_file() {
  local file="$1" line key value
  [ -f "$file" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*) continue ;; esac
    if ! printf '%s' "$line" | grep -Eq '^CARTES_[A-Z0-9_]+=.*$'; then
      die "invalid line in $file (expected CARTES_NAME=value): $line"
    fi
    key="${line%%=*}"
    value="${line#*=}"
    case "$value" in \"*\") value="${value#\"}"; value="${value%\"}" ;; esac
    case "$value" in \'*\') value="${value#\'}"; value="${value%\'}" ;; esac
    if [ -z "${!key:-}" ]; then
      export "$key=$value"
    fi
  done < "$file"
}

require_venv() {
  local py="$CARTES_ROOT/.venv/bin/python"
  [ -x "$py" ] || die "missing $CARTES_ROOT/.venv; run ./scripts/bootstrap.sh first"
  PYTHON="$py"
}

cartes() {
  require_venv
  "$PYTHON" -m cartes --repo-root "$CARTES_ROOT" "$@"
}

usage_version() {
  printf 'usage: %s --version <upstream>-c<N> %s\n' "$(basename "$0")" "${1:-}" >&2
  exit 2
}

load_env_file "${CARTES_ENV_FILE:-$CARTES_ROOT/.env}"
