#!/usr/bin/env bash
# Manage the disposable build VMs (CARTES_BUILD_BACKEND=vm). See docs/build.md.
#
#   ./scripts/vm.sh provision [--force] [--keep-failed]   create the golden image
#   ./scripts/vm.sh status                                Tart, golden image, VMs
#   ./scripts/vm.sh clean [--goldens]                     delete leftover VMs
#
# `./scripts/build.sh` provisions the golden image automatically when it is missing.
source "$(dirname "$0")/lib.sh"

[ "$#" -ge 1 ] || { sed -n '4,8p' "$0" >&2; exit 2; }
cmd="$1"; shift
case "$cmd" in
  provision|status|clean) cartes "vm-$cmd" "$@" ;;
  -h|--help) sed -n '2,9p' "$0" ;;
  *) die "unknown command: $cmd" ;;
esac
