#!/usr/bin/env bash
# Verify tickets, Gatekeeper, and the final native report; assemble assets (stage: verified).
# usage: ./scripts/verify.sh --version <upstream>-c<N> [--report <final-report.json>] [--launch-only]
# Without --report (vm backend) the final test runs in a clean VM; its GUI checks are
# automated (docs/native-gui-checks.md).
source "$(dirname "$0")/lib.sh"
[ "$#" -ge 2 ] || usage_version "[--report <final-report.json>] [--launch-only]"
cartes verify "$@"
