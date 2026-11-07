#!/usr/bin/env bash
# Create the per-project .venv from the lockfile. Never touches system Python.
# usage: ./scripts/bootstrap.sh [--dev]
source "$(dirname "$0")/lib.sh"

dev=0
for arg in "$@"; do
  case "$arg" in
    --dev) dev=1 ;;
    -h|--help) echo "usage: $0 [--dev]"; exit 0 ;;
    *) die "unknown argument: $arg" ;;
  esac
done

command -v uv >/dev/null 2>&1 || die "uv is required (brew install uv)"
cd "$CARTES_ROOT"
if [ "$dev" -eq 1 ]; then
  uv sync --locked --extra dev
else
  uv sync --locked --no-dev
fi
"$CARTES_ROOT/.venv/bin/python" -m cartes --repo-root "$CARTES_ROOT" validate
echo "OK: bootstrap complete"
