#!/usr/bin/env bash
# Run tests.
#   ./scripts/test.sh                 container suite via docker-compose (CI uses this)
#   ./scripts/test.sh --local         same suite in the local .venv (fast iteration)
#   ./scripts/test.sh --native --version <v> --report <candidate-report.json>
#                                     native release gate (stage: tested)
source "$(dirname "$0")/lib.sh"

mode="${1:---container}"
case "$mode" in
  --container)
    command -v docker-compose >/dev/null 2>&1 || die "docker-compose is required"
    cd "$CARTES_ROOT"
    docker-compose build tests
    docker-compose run --rm tests
    ;;
  --local)
    require_venv
    cd "$CARTES_ROOT"
    "$CARTES_ROOT/tests/run_checks.sh"
    ;;
  --native)
    shift
    [ "$#" -ge 4 ] || die "usage: $0 --native --version <v> --report <report.json>"
    cartes test "$@"
    ;;
  -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
  *) die "unknown option: $mode" ;;
esac
