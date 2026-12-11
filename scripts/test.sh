#!/usr/bin/env bash
# Run tests.
#   ./scripts/test.sh                 container suite via docker-compose (CI uses this)
#   ./scripts/test.sh --local         same suite in the local .venv (fast iteration)
#   ./scripts/test.sh --native --version <v> [--report <candidate-report.json>]
#                                     native release gate (stage: tested). Without
#                                     --report (vm backend) the candidate runs in a
#                                     throwaway VM and the in-guest checker runs every check.
source "$(dirname "$0")/lib.sh"

mode="${1:---container}"
case "$mode" in
  --container)
    command -v docker-compose >/dev/null 2>&1 || die "docker-compose is required"
    cd "$CARTES_ROOT"
    mkdir -p build/test-results
    chmod 0777 build/test-results
    : > build/test-results/junit.xml
    chmod 0666 build/test-results/junit.xml
    docker-compose build tests
    docker-compose run --rm tests
    test -s build/test-results/junit.xml || die "container test report missing"
    ;;
  --local)
    require_venv
    cd "$CARTES_ROOT"
    "$CARTES_ROOT/tests/run_checks.sh"
    ;;
  --native)
    shift
    [ "$#" -ge 2 ] || die "usage: $0 --native --version <v> [--report <report.json>] [--automated-only]"
    cartes test "$@"
    ;;
  -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
  *) die "unknown option: $mode" ;;
esac
