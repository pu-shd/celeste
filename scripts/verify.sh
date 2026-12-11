#!/usr/bin/env bash
# Verify tickets, Gatekeeper, and the final native report; assemble assets (stage: verified).
# usage: ./scripts/verify.sh --version <upstream>-c<N> [--report <final-report.json>] [--automated-only]
# Without --report (vm backend) the final test runs unattended in a clean VM.
source "$(dirname "$0")/lib.sh"
[ "$#" -ge 2 ] || usage_version "[--report <final-report.json>] [--automated-only]"
cartes verify "$@"
