#!/usr/bin/env bash
# Local release driver. Each stage validates its prerequisites and recorded hashes, and
# can be re-run after an interruption.
#
#   ./scripts/release.sh prepare   --version 4.3-5054-c1 [--provisional]
#   ./scripts/release.sh boundary-check --version 4.3-5054-c1
#   ./scripts/release.sh build     --version 4.3-5054-c1
#   ./scripts/release.sh test      --version 4.3-5054-c1 --report candidate.json
#   ./scripts/release.sh sign      --version 4.3-5054-c1
#   ./scripts/release.sh notarize  --version 4.3-5054-c1 [--dry-run]
#   ./scripts/release.sh verify    --version 4.3-5054-c1 --report final.json
#   ./scripts/release.sh publish   --version 4.3-5054-c1 --dry-run
#   ./scripts/release.sh publish   --version 4.3-5054-c1
#   ./scripts/release.sh status    --version 4.3-5054-c1
source "$(dirname "$0")/lib.sh"

[ "$#" -ge 1 ] || { sed -n '5,14p' "$0" >&2; exit 2; }
stage="$1"; shift
case "$stage" in
  prepare|boundary-check|build|test|sign|notarize|verify|publish|status)
    cartes "$stage" "$@" ;;
  -h|--help) sed -n '2,14p' "$0" ;;
  *) die "unknown stage: $stage" ;;
esac
