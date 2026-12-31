#!/bin/zsh
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
#
# End-to-end Settings and restart check of the real Celeste app. Runs once,
# detached, inside the disposable build VM, never on a workstation.
#
# usage: [CELESTE_SOURCE=<source tree>] settings-e2e.zsh <work dir> <app bundle>
#
# The bundle should sit in a folder whose name has a space ("Celeste Test.app"),
# as the restart once failed there. The app runs with a fresh profile under
# <work dir>/home and with settings-driver.dylib (built here from
# settings-driver.m) loaded through DYLD_INSERT_LIBRARIES; see that file for
# what is checked and how. This script then checks from outside that:
#   - the first process quit after Restart was chosen;
#   - a new process started from the same executable path;
#   - the new process shows the screen resolution choice that was made.
# Results: <work dir>/report.tsv ("name<TAB>ok|fail<TAB>detail"),
# <work dir>/summary ("PASS: <n> ..." or "FAILED: ...") and <work dir>/done
# ("exit <status>"); the exit status is non-zero if any check failed. Every wait has a deadline; the whole run is
# bounded by CELESTE_E2E_BUDGET seconds (default 600).
set -euo pipefail
setopt null_glob

[[ $# -eq 2 ]] || { print -u2 "usage: settings-e2e.zsh <work dir> <app bundle>"; exit 2; }
W=${1:A} APP=${2:A}
EXE="$APP/Contents/MacOS/celeste"
BUDGET=${CELESTE_E2E_BUDGET:-600}
HERE=${0:A:h}
START=$SECONDS
REPORT=$W/report.tsv

mkdir -p "$W"
rm -rf "$W/home" "$W/tmp" "$W"/phase* "$W/driver.log" "$W/done" "$REPORT" "$W/app.log"
mkdir -p "$W/home" "$W/tmp"

record() { print -r -- "$1	$2	$3" >> "$REPORT"; }
left() { print $((BUDGET - (SECONDS - START))); }
pids() { /usr/bin/pgrep -f "^$EXE" 2>/dev/null || true; }
# A process that exited but was not reaped yet still answers kill -0.
gone() { local state; state=$(/bin/ps -p $1 -o stat= 2>/dev/null || true); [[ -z $state || $state == Z* ]]; }

finish() {
  local rc=$?
  [[ -n ${WEB:-} ]] && /bin/kill -TERM $WEB 2>/dev/null || true
  for pid in $(pids); do /bin/kill -TERM $pid 2>/dev/null || true; done
  sleep 2
  for pid in $(pids); do /bin/kill -KILL $pid 2>/dev/null || true; done
  for phase in phase1 phase2; do
    [[ -f $W/$phase.tsv ]] && cat "$W/$phase.tsv" >> "$REPORT"
  done
  local passed failed skipped
  passed=$(/usr/bin/awk -F '\t' '$2 == "ok"' "$REPORT" | /usr/bin/wc -l | tr -d ' ')
  skipped=$(/usr/bin/awk -F '\t' '$2 == "skip"' "$REPORT" | /usr/bin/wc -l | tr -d ' ')
  failed=$(/usr/bin/awk -F '\t' '$2 != "ok" && $2 != "skip"' "$REPORT" | /usr/bin/wc -l | tr -d ' ')
  (( failed == 0 )) || rc=1
  if (( rc == 0 )); then
    print "PASS: $passed settings end-to-end checks, $skipped skipped" > "$W/summary"
  else
    print "FAILED: $failed of $((passed + failed)) settings end-to-end checks, $skipped skipped" > "$W/summary"
  fi
  print "exit $rc after $((SECONDS - START))s" > "$W/done"
  exit $rc
}
trap finish EXIT

# Wait until a command succeeds or the deadline passes.
wait_for() {
  local seconds=$1; shift
  local until=$((SECONDS + seconds))
  while (( SECONDS < until && $(left) > 0 )); do
    "$@" && return 0
    sleep 1
  done
  return 1
}

[[ -x $EXE ]] || { record e2e.app fail "no executable at $EXE"; exit 1; }
/usr/bin/timeout 120 /usr/bin/clang -fobjc-arc -dynamiclib -framework AppKit \
  -o "$W/settings-driver.dylib" "$HERE/settings-driver.m" </dev/null
record e2e.driver ok "built"

# A fresh profile that has been through first use, so no first-time setup or
# release notes wait for an answer (as the packaging checker seeds its own).
# The location is a made-up test value.
P="$W/home/Library/Application Support/Celeste"
SOURCE=${CELESTE_SOURCE:-$HERE/../..}
VERSION=$(/usr/bin/sed -n "s/^ *cdcver = '\(.*\)';/\1/p" "$SOURCE/skychart/cdc_version.inc")
[[ -n $VERSION ]] || { record e2e.profile fail "no cdcver in $SOURCE"; exit 1; }
mkdir -p "$P"
{
  print -r -- "[main]"
  print -r -- "version=$VERSION"
  print -r -- "ConfirmDownload=0"
  # A local server answers with a browser security check page, as
  # ap-i.net's host can, so the checks need no outside server: comets must
  # then come from NASA/JPL, and the satellites' first source shows the
  # browser route until the driver serves a real file in its place.
  print -r -- "CometUrlCount=1"
  print -r -- "CometUrl1=http://127.0.0.1:8765/comets.txt"
  print -r -- "TleUrlCount=3"
  print -r -- "TleUrl1=http://127.0.0.1:8765/check.txt"
  print -r -- "TleUrl2=https://celestrak.org/NORAD/elements/gp.php?GROUP=visual&FORMAT=tle"
  print -r -- "TleUrl3=https://www.mmccants.org/programs/qsmag.zip"
  print -r -- "[observatory]"
  print -r -- "ObsLatitude=46.2"
  print -r -- "ObsLongitude=-6.15"
  print -r -- "ObsName=Test"
  print -r -- "ObsTZ=Etc/UTC"
} > "$P/skychart.ini"
mkdir -p "$W/web"
print -r -- '<!DOCTYPE html><html><head><title>Test de sécurité / Security check...</title></head><body><div class="captcha-challenge"></div></body></html>' > "$W/web/comets.txt"
/bin/cp "$W/web/comets.txt" "$W/web/check.txt"
/usr/bin/python3 -m http.server 8765 --bind 127.0.0.1 --directory "$W/web" </dev/null >"$W/web.log" 2>&1 &
WEB=$!
# The command server stays off, as by default. Start Celeste
# itself, not through nohup or timeout: dyld drops DYLD_* variables when it
# starts a protected system binary, so its child would not get the driver.
HOME="$W/home" TMPDIR="$W/tmp/" CELESTE_E2E_DIR="$W" \
  DYLD_INSERT_LIBRARIES="$W/settings-driver.dylib" \
  "$EXE" </dev/null >>"$W/app.log" 2>&1 &
FIRST=$!
disown
record e2e.launch ok "pid $FIRST"

if wait_for 300 test -f "$W/phase1.tsv"; then
  record e2e.phase1 ok "driver finished its checks"
else
  record e2e.phase1 fail "driver did not finish; see driver.log"
  exit 1
fi

if wait_for 60 gone $FIRST; then
  record restart.quit ok "pid $FIRST exited"
else
  record restart.quit fail "pid $FIRST still running"
  exit 1
fi

if wait_for 180 test -f "$W/phase2-state"; then
  second=$(sed -n 's/^pid=//p' "$W/phase2-state")
  exe=$(sed -n 's/^executable=//p' "$W/phase2-state")
  before=$(sed -n 's/^scaling_before=//p' "$W/phase1-state")
  after=$(sed -n 's/^scaling_after=//p' "$W/phase2-state")
  [[ $second != $FIRST ]] && record restart.new_process ok "pid $second" \
    || record restart.new_process fail "same pid $second"
  [[ $exe == $EXE ]] && record restart.same_executable ok "$exe" \
    || record restart.same_executable fail "$exe"
  [[ -n $before && -n $after && $before != $after ]] \
    && record restart.choice_kept ok "before $before, after $after" \
    || record restart.choice_kept fail "before $before, after $after"
else
  record restart.reopened fail "Celeste did not open again within 180 s"
  exit 1
fi

# Phase 2 runs the Command-W checks next and then quits by itself.
wait_for 120 gone "$second" \
  || record close_key.finished fail "Celeste was still open 120 s after it reopened"
