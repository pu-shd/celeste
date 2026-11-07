#!/usr/bin/env bash
# Publish verified bytes to the GitHub release and write evidence (stage: published).
# usage: ./scripts/publish.sh --version <upstream>-c<N> [--dry-run]
source "$(dirname "$0")/lib.sh"
[ "$#" -ge 2 ] || usage_version "[--dry-run]"
cartes publish "$@"
