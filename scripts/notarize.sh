#!/usr/bin/env bash
# Notarize and staple the app and DMG; resumes in-flight submissions (stage: notarized).
# usage: ./scripts/notarize.sh --version <upstream>-c<N> [--dry-run]
source "$(dirname "$0")/lib.sh"
[ "$#" -ge 2 ] || usage_version "[--dry-run]"
cartes notarize "$@"
