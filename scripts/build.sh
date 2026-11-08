#!/usr/bin/env bash
# Compile in the isolated build environment (VM or build account) and capture the
# candidate (stage: built).
# usage: ./scripts/build.sh --version <upstream>-c<N> [--keep-vm]
source "$(dirname "$0")/lib.sh"
[ "$#" -ge 2 ] || usage_version ""
cartes build "$@"
