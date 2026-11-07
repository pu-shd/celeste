#!/usr/bin/env bash
# Fetch, verify, patch, and snapshot pinned sources (release stage: prepared).
# usage: ./scripts/fetch.sh --version <upstream>-c<N> [--provisional]
source "$(dirname "$0")/lib.sh"
[ "$#" -ge 2 ] || usage_version "[--provisional]"
cartes prepare "$@"
