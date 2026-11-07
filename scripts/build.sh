#!/usr/bin/env bash
# Compile as the unprivileged build account and capture the candidate (stage: built).
# usage: ./scripts/build.sh --version <upstream>-c<N> 
source "$(dirname "$0")/lib.sh"
[ "$#" -ge 2 ] || usage_version ""
cartes build "$@"
