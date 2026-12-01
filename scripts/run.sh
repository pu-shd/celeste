#!/usr/bin/env bash
# Run Celeste natively and produce a native test report.
#
# usage:
#   ./scripts/run.sh launch <path to app or distribution folder>
#   ./scripts/run.sh report candidate <distribution folder> <candidate-manifest.json> <out.json>
#   ./scripts/run.sh report final <installed app or distribution folder> <dmg> <out.json>
#
# Run reports in a logged-in GUI session of a non-administrator account (candidate) or on a
# clean Mac without the development toolchain, with the DMG downloaded so quarantine is
# intact (final). The report records explicit pass/fail results for every required check.
source "$(dirname "$0")/lib.sh"

[ "$#" -ge 2 ] || { sed -n '3,7p' "$0" >&2; exit 2; }
mode="$1"; shift
case "$mode" in
  launch)
    dist="$1"
    cartes open-app --dist "$dist" --wait
    ;;
  report)
    [ "$#" -eq 4 ] || die "report needs: <kind> <dist> <subject> <out.json>"
    kind="$1"; dist="$2"; subject="$3"; out="$4"
    [ -d "$dist" ] || die "distribution folder not found: $dist"
    [ -f "$subject" ] || die "subject $subject not found"
    if [ "$kind" = final ]; then
      # Final checks run against bytes as users receive them: quarantine must be present.
      /usr/bin/xattr -p com.apple.quarantine "$subject" >/dev/null 2>&1 \
        || die "$subject has no quarantine attribute; download it from the release first"
    fi
    cartes native-report --kind "$kind" --dist "$dist" --subject "$subject" --output "$out"
    ;;
  *) die "unknown mode: $mode" ;;
esac
