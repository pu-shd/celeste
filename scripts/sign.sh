#!/usr/bin/env bash
# Sign the tested candidate with the explicitly configured Developer ID (stage: signed).
# usage: ./scripts/sign.sh --version <upstream>-c<N> 
source "$(dirname "$0")/lib.sh"
[ "$#" -ge 2 ] || usage_version ""
cartes sign "$@"
