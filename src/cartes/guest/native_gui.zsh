#!/bin/zsh
# SPDX-License-Identifier: GPL-2.0-or-later
# Automated native GUI checks; runs once, detached, inside the disposable test VM.
#
# usage: native_gui.zsh <work dir> <app bundle> <main executable> <varobs bundle>
#                       <varobs executable> <profile directory name> <plain|quarantined>
#                       <settings version>
#
# The settings version is Celeste's cdcver, written to the seeded profile. An older one
# makes Celeste treat the run as an upgrade: startup then waits on the modal Release
# Notes window, the chart is never laid out, and the chart checks see a 10x10 picture.
#
# The host copies this script and native_gui.js into <work dir>, starts it with
# nohup, polls for <work dir>/done with short SSH calls and copies back report.json
# and evidence.tar. Everything here stays inside the guest: the app is driven through
# its own loopback command server (opted in through the test profile only), pictures
# the app writes are analysed with native_gui.js under osascript, and windows are
# counted with CGWindowListCopyWindowInfo. No input events, no screen capture.
#
# Every external command runs under /usr/bin/timeout with stdin from /dev/null, every
# wait has its own deadline, and the whole run is bounded by CARTES_GUI_BUDGET seconds
# (default 900).
#
# Blocking prompts: nobody can answer a dialog in the VM, so the checker looks for the
# windows of the system agents that show them (native_gui.js dialogs) while it waits
# for the app and between checks. A prompt it did not expect fails every remaining
# check at once with the prompt's owner and size (its title and text need Screen
# Recording, which the test image does not grant; the matching unified log lines are
# kept as evidence instead). System Events is not used: asking it for window text
# raises an Automation consent prompt of its own.
#
# With "quarantined", the app is a quarantined download (final test); Gatekeeper's own
# assessment (spctl) was recorded by the host before this runs. The checker first marks
# the quarantine record user-approved, which is what clicking Open in the first-launch
# prompt stores, and opens the app once (gatekeeper.first_launch). If Gatekeeper still
# shows its prompt, the checker records it (owner, size and syspolicyd's "Prompt
# shown" log line), ends the held app process so the prompt goes away unanswered, and
# removes the quarantine attribute for the GUI checks. Nothing answers the prompt. If
# it stays on screen, every check fails at once.
set -euo pipefail
setopt null_glob

[[ $# -eq 8 && ( $7 == plain || $7 == quarantined ) && $8 =~ '^[0-9]+\.[0-9]+[a-z]?$' ]] || { print -u2 "usage: native_gui.zsh <work> <app> <exe> <varobs app> <varobs exe> <profile> <plain|quarantined> <settings version>"; exit 2; }
W=$1 APP=$2 EXE=$3 VAROBS=$4 VAROBS_EXE=$5 PROFILE_NAME=$6 MODE=$7 CONFIG_VERSION=$8
QUARANTINE=com.apple.quarantine
DIALOG_LOG='process == "CoreServicesUIAgent" OR process == "syspolicyd" OR process == "UserNotificationCenter"'
BUDGET=${CARTES_GUI_BUDGET:-900}
PORT=3292
CHART_DATE=2026-03-20T21:00:00
P="$HOME/Library/Application Support/$PROFILE_NAME"
R=$W/results E=$W/evidence T=$W/tmp
JS=$W/native_gui.js
CRASH_DIR="$HOME/Library/Logs/DiagnosticReports"
mkdir -p "$R" "$E" "$T"
rm -f "$W/done" "$W/report.json" "$W/evidence.tar"
START=$SECONDS

finish() {
  local rc=$?
  stop_app || true
  t 20 /usr/bin/pkill -x "$VAROBS_EXE" || true
  t 20 /usr/bin/pkill -x xplanet || true
  t 60 /usr/bin/osascript -l JavaScript "$JS" report "$R" > "$W/report.json" || true
  (cd "$E" && t 60 /usr/bin/tar -cf "$W/evidence.tar" .) || true
  print "exit $rc after $((SECONDS - START))s" > "$W/done"
}
trap finish EXIT

# Bounded command: t <seconds> <argv...>; stdin is always /dev/null.
t() { local s=$1; shift; /usr/bin/timeout -k 5 "$s" "$@" </dev/null; }
left() { print $((BUDGET - (SECONDS - START))); }
log() { print -r -- "[$((SECONDS - START))s] $*"; }
js() { t 120 /usr/bin/osascript -l JavaScript "$JS" "$@"; }
get() { t 10 /usr/bin/plutil -extract "$2" raw -o - "$1" 2>/dev/null || print -r -- "${3:-}"; }

record() {  # record <check> <pass|fail> <detail>
  print -r -- "$2" > "$R/$1.status"
  print -r -- "$3" > "$R/$1.detail"
  log "$1: $2: $3"
}

# Send command lines to the app's command server on one connection; replies on stdout.
srv() {
  local wait=${SRV_WAIT:-3}
  { local c; for c in "$@"; do printf '%s\r\n' "$c"; done; sleep "$wait"; } \
    | /usr/bin/timeout -k 5 $((wait + 30)) /usr/bin/nc -w 15 127.0.0.1 $PORT || true
}

app_pid() { t 10 /usr/bin/pgrep -n -x "$EXE" || true; }
# The app is up when its command server accepts connections. A process alone is not
# enough: macOS holds a launched process while Gatekeeper's prompt waits for an answer.
app_up() { t 5 /usr/bin/nc -z 127.0.0.1 $PORT 2>/dev/null; }
window_count() {  # window_count <pid>
  local f=$T/windows.json
  js windows "$1" > "$f" || true
  t 10 /usr/bin/plutil -extract windows raw -o - "$f" 2>/dev/null || print 0
}
crash_list() { t 20 /bin/ls -1 "$CRASH_DIR" 2>/dev/null | /usr/bin/sort || true; }

# Prints "owner WxH[ "title"]; ..." for each blocking system prompt on screen, nothing
# when there is none. A failed scan counts as a prompt: the run cannot tell.
dialog_scan() {
  local f=$T/dialogs.json n i title out=()
  if ! js dialogs > "$f" || [[ $(get "$f" ok false) != true ]]; then
    print -r -- "window list unavailable"
    return
  fi
  n=$(get "$f" dialogs 0)
  (( n > 0 )) || return 0
  cp "$f" "$E/dialogs-$((SECONDS - START))s.json"
  for (( i = 0; i < n; i++ )); do
    title=$(get "$f" "dialogs.$i.title")
    out+=("$(get "$f" "dialogs.$i.owner" unknown) $(get "$f" "dialogs.$i.width" 0)x$(get "$f" "dialogs.$i.height" 0)${title:+ \"$title\"}")
  done
  print -r -- "${(j:; :)out}"
}

# Saves the prompt agents' recent log lines as evidence and prints up to three of them.
dialog_log() {  # dialog_log <evidence name> <since>
  t 60 /usr/bin/log show --start "$2" --style compact --predicate "$DIALOG_LOG" > "$E/$1.log" 2>&1 || true
  /usr/bin/grep -E 'Prompt shown|code-evaluation prompt|syspolicy.*(denied|rejected|blocked)' "$E/$1.log" \
    | /usr/bin/tail -3 | /usr/bin/cut -c1-300 || true
}

DIALOG=""
blocked() {  # fail every check not yet decided because of an unexpected prompt, then stop
  local why="blocked by a system prompt nobody can answer in the VM: $1"
  local since=$2 lines c
  lines=$(dialog_log blocking-prompt "$since")
  for c in $all_checks; do
    [[ $(<"$R/$c.status") == fail && $(<"$R/$c.detail") == "not run:"* ]] \
      && record "$c" fail "$why${lines:+; log: ${(j: | :)${(f)lines}}}"
  done
  exit 0
}

seed_profile() {  # seed_profile <dss url or empty>
  mkdir -p "$P"
  {
    print -r -- "[main]"
    print -r -- "version=$CONFIG_VERSION"
    print -r -- "ConfirmDownload=0"
    print -r -- "AutostartServerOptIn=1"
    print -r -- "ServerIPaddr=127.0.0.1"
    print -r -- "ServerIPport=$PORT"
    print -r -- "[observatory]"
    print -r -- "ObsLatitude=46.2"
    print -r -- "ObsLongitude=-6.15"
    print -r -- "ObsName=Geneva"
    print -r -- "ObsTZ=Europe/Zurich"
    print -r -- "[dss]"
    print -r -- "OnlineDSS=1"
    print -r -- "OnlineDSSid=5"
    if [[ -n $1 ]]; then print -r -- "DSSurl5=$1"; fi
  } > "$P/skychart.ini"
}

# Quit through the command server's SHUTDOWN (the File > Quit path): Celeste can
# crash when it is ended with SIGTERM, and that crash report would fail the run's
# crash check and put up a "quit unexpectedly" prompt. Signals are the fallback.
quit_app() {
  local i
  [[ -z $(app_pid) ]] && return 0
  if app_up; then
    srv SHUTDOWN > /dev/null
    for i in {1..20}; do [[ -z $(app_pid) ]] && return 0; sleep 1; done
  fi
  t 20 /usr/bin/pkill -x "$EXE" || true
  for i in {1..20}; do [[ -z $(app_pid) ]] && return 0; sleep 1; done
  t 20 /usr/bin/pkill -KILL -x "$EXE" || true
  sleep 2
}

# Celeste's command server binds its port without SO_REUSEADDR. After SHUTDOWN the
# server's side of the last connection stays in TIME_WAIT on $PORT for about 30s, and
# an app opened in that time logs "Address already in use" and listens on a random
# port the checker cannot find. Each quit therefore waits until no local socket uses
# $PORT before the next launch.
port_held() {  # port_held <netstat -an output>; true while a local address uses $PORT
  print -r -- "$1" | /usr/bin/awk -v p="$PORT" '$4 ~ ("[.]" p "$") { held = 1 } END { exit !held }'
}
wait_port_free() {
  local i
  for i in {1..60}; do
    port_held "$(t 10 /usr/sbin/netstat -an -p tcp 2>/dev/null || true)" || return 0
    sleep 1
  done
  log "port $PORT still in use 60s after the app quit"
  return 1
}
stop_app() {
  quit_app
  wait_port_free || true
}

# Why the command server did not answer, from Celeste's own trace: names the port the
# app fell back to when $PORT was busy. Prints nothing when the trace says nothing.
server_note() {
  local line
  line=$(/usr/bin/grep -h -m1 -E 'different than the configured port' "$P/cdc_trace.txt" 2>/dev/null || true)
  [[ -n $line ]] && print -r -- "; Celeste's trace: ${line#*  }"
  return 0
}

# Opens the app and waits up to 90s for its command server. Returns 2 with DIALOG set
# as soon as a blocking system prompt appears instead.
start_app() {
  DIALOG=""
  t 30 /usr/bin/open -n "$APP" || return 1
  local deadline=$((SECONDS + 90)) previous=""
  while (( SECONDS < deadline )); do
    if app_up; then
      sleep 3
      [[ $(srv GETFOV) == *"OK!"* ]] && return 0
    fi
    # A window that is still there on the next scan is a prompt, not a passing
    # "verifying" panel.
    DIALOG=$(dialog_scan)
    [[ -n $DIALOG && $DIALOG == "$previous" ]] && return 2
    previous=$DIALOG
    sleep 2
  done
  DIALOG=""
  return 1
}

png_ok() {  # png_ok <png> <min width>; prints a summary, status via return code
  local f=$T/png.json
  js png "$1" > "$f" || true
  local w=$(get "$f" width 0) lit=$(get "$f" lit_fraction 0) range=$(get "$f" luminance_range 0)
  local colours=$(get "$f" colours_sampled 0)
  print -r -- "${w}x$(get "$f" height 0) px, ${colours} sampled colours, luminance range ${range}, lit ${lit}"
  (( w >= $2 && colours >= 20 && range >= 100 )) && (( lit > 0.02 ))
}

all_checks=(render.default_chart ephemeris.planets catalog.stars details.html
  xplanet.planet_image network.https_download telescope.indi_or_ascom_dialog
  dss.html_dialog launch.varobs)
[[ $MODE == quarantined ]] && all_checks=(gatekeeper.first_launch $all_checks)
for c in $all_checks; do record "$c" fail "not run: the checker stopped before this check"; done

# ------------------------------------------------------------------------- first launch
# Only for a quarantined download: see the header. Every wait here is bounded.
wait_up_or_prompt() {  # wait_up_or_prompt <seconds>; sets STATE to up, prompt or neither
  local deadline=$((SECONDS + $1)) previous=""
  STATE=neither DIALOG=""
  while (( SECONDS < deadline )); do
    if app_up; then STATE=up; return; fi
    DIALOG=$(dialog_scan)
    # Gatekeeper may first show a short "verifying" window from the same agent; only a
    # window that is still there on the next scan counts as a prompt.
    if [[ -n $DIALOG && $DIALOG == "$previous" ]]; then STATE=prompt; return; fi
    previous=$DIALOG
    sleep 3
  done
  DIALOG=""
}

first_launch() {
  local q since=$(/bin/date '+%Y-%m-%d %H:%M:%S') lines i
  q=$(t 10 /usr/bin/xattr -p $QUARANTINE "$APP" 2>/dev/null || true)
  if [[ -z $q || $q != *";"* ]]; then
    record gatekeeper.first_launch fail "the installed app has no quarantine record, so the first launch was not tested"
    return 0
  fi
  local flags=$(( 16#${q%%;*} | 16#40 ))
  local approved="$(printf '%04x' $flags);${q#*;}"
  t 10 /usr/bin/xattr -w $QUARANTINE "$approved" "$APP"
  t 30 /usr/bin/open -n "$APP" || true
  wait_up_or_prompt 45
  lines=$(dialog_log first-launch "$since")
  case $STATE in
    up)
      stop_app
      record gatekeeper.first_launch pass "with the quarantine record marked user-approved ($q -> $approved), as clicking Open leaves it, the app opened without a prompt"
      ;;
    prompt)
      local shown=$DIALOG
      # macOS holds the launched process while the prompt waits; ending it withdraws
      # the prompt without answering it.
      t 20 /usr/bin/pkill -KILL -x "$EXE" || true
      for i in {1..10}; do DIALOG=$(dialog_scan); [[ -z $DIALOG ]] && break; sleep 2; done
      if [[ -n $DIALOG ]]; then
        record gatekeeper.first_launch fail "Gatekeeper prompted ($shown) although the quarantine record was marked user-approved, and the prompt stayed after the held process ended${lines:+; log: ${(j: | :)${(f)lines}}}"
        blocked "$DIALOG" "$since"
      fi
      t 30 /usr/bin/xattr -dr $QUARANTINE "$APP" || true
      record gatekeeper.first_launch pass "Gatekeeper still showed its first-launch prompt ($shown) with the quarantine record marked user-approved; the prompt was withdrawn unanswered by ending the held process, and the quarantine attribute was removed for the GUI checks${lines:+; log: ${(j: | :)${(f)lines}}}"
      ;;
    *)
      record gatekeeper.first_launch fail "within 45s the app neither opened nor showed a prompt${lines:+; log: ${(j: | :)${(f)lines}}}"
      blocked "the first open neither started the app nor showed a prompt" "$since"
      ;;
  esac
}

# ------------------------------------------------------------------------- start
stop_app
rm -rf "$P"
seed_profile ""
[[ $MODE == quarantined ]] && first_launch
since=$(/bin/date '+%Y-%m-%d %H:%M:%S')
start_app || {
  rc=$?
  (( rc == 2 )) && blocked "$DIALOG" "$since"
  for c in $all_checks; do
    record "$c" fail "the app did not answer on its command server within 90s and no system prompt was on screen$(server_note)"
  done
  exit 0
}
PID=$(app_pid)
log "app pid $PID, $(window_count "$PID") window(s)"

# ------------------------------------------------------------------------- render.default_chart
check_render() {
  local base=$W/chart
  srv "SETDATE $CHART_DATE" REDRAW "SAVE $base.cdc3" "SAVEIMG PNG $E/default-chart.png 90" > "$T/render.txt"
  [[ -s $base.cdc3 ]] || { record render.default_chart fail "SAVE did not write the chart settings"; return; }
  local v
  cp "$base.cdc3" "$W/control.cdc3"
  /usr/bin/sed -E 's/^ShowStars=1/ShowStars=0/' "$base.cdc3" > "$W/nostars.cdc3"
  /usr/bin/sed -E 's/^(ShowGrid|ShowEqGrid|ShowGridNum)=1/\1=0/' "$base.cdc3" > "$W/nogrid.cdc3"
  /usr/bin/sed -E 's/^ShowLabelAll=1/ShowLabelAll=0/' "$base.cdc3" > "$W/nolabels.cdc3"
  for v in control nostars nogrid nolabels; do
    srv "LOAD $W/$v.cdc3" > /dev/null
    SRV_WAIT=5 srv "SELECTCHART $v" REDRAW "SAVEIMG BMP $T/$v.bmp 100" > "$T/$v.txt"
    srv "CLOSECHART $v" > /dev/null
  done
  js bmp "$T/control.bmp" > "$T/control.json" || true
  local w=$(get "$T/control.json" width 0) h=$(get "$T/control.json" height 0)
  local stars=$(get "$T/control.json" point_sources 0)
  local ds dg dl
  js diff "$T/control.bmp" "$T/nostars.bmp" > "$T/d1.json" || true
  js diff "$T/control.bmp" "$T/nogrid.bmp" > "$T/d2.json" || true
  js diff "$T/control.bmp" "$T/nolabels.bmp" > "$T/d3.json" || true
  ds=$(get "$T/d1.json" changed_pixels -1)
  dg=$(get "$T/d2.json" changed_pixels -1)
  dl=$(get "$T/d3.json" changed_pixels -1)
  local detail="${w}x${h} chart at $CHART_DATE (default projection and field): $stars point sources; pixels that change when turned off: stars $ds, grid $dg, labels $dl"
  if (( w >= 400 && h >= 300 && stars >= 200 && ds >= 1000 && dg >= 1000 && dl >= 300 )); then
    record render.default_chart pass "$detail"
  else
    record render.default_chart fail "$detail (need >=200 sources, stars/grid >=1000 px, labels >=300 px)"
  fi
}

# ------------------------------------------------------------------------- ephemeris.planets
check_planets() {
  local p
  : > "$T/find.txt"
  for p in Mercury Venus Mars Jupiter Saturn Uranus Neptune; do
    srv "FIND 8 $p" >> "$T/find.txt"
  done
  js planets "$T/find.txt" > "$T/planets.json" || true
  local i n=0 worst=0 bad=() summary=()
  for i in {0..6}; do
    local name=$(get "$T/planets.json" "planets.$i.name" "?")
    local found=$(get "$T/planets.json" "planets.$i.found" false)
    local err=$(get "$T/planets.json" "planets.$i.error_degrees" 99)
    if [[ $found != true ]]; then bad+=("$name not found"); continue; fi
    summary+=("$name ${err}°")
    (( err > 0.3 )) && bad+=("$name off by ${err}°")
    n=$((n + 1))
  done
  srv "SEARCH Jupiter" > "$T/search.txt"
  js search "$T/search.txt" > "$T/search.json" || true
  local sra=$(get "$T/search.json" found.ra "") sde=$(get "$T/search.json" found.dec "")
  local fra=$(get "$T/planets.json" planets.3.ra_hours "") fde=$(get "$T/planets.json" planets.3.dec_degrees "")
  local sep=99
  if [[ -n $sra && -n $fra ]]; then
    js separation "$sra" "$sde" "$fra" "$fde" > "$T/sep.json" || true
    sep=$(get "$T/sep.json" degrees 99)
  fi
  (( sep <= 0.01 )) || bad+=("SEARCH Jupiter did not return the FIND position (${sep}°)")
  SRV_WAIT=4 srv "SEARCH Jupiter" "SETFOV 2" REDRAW "SAVEIMG BMP $T/jupiter.bmp 100" \
    "SAVEIMG PNG $E/jupiter-chart.png 90" > /dev/null
  js centre "$T/jupiter.bmp" 80 > "$T/centre.json" || true
  local peak=$(get "$T/centre.json" brightest.peak 0) off=$(get "$T/centre.json" brightest.offset 99)
  (( peak >= 150 && off <= 60 )) || bad+=("no bright disc at the chart centre after SEARCH Jupiter (peak $peak, offset $off px)")
  local detail="$n/7 planets found by FIND; offsets from an independent Keplerian model: ${(j:, :)summary}; SEARCH Jupiter centred the chart ($sep° from FIND) with a disc of peak $peak at $off px"
  if (( ${#bad} == 0 )); then
    record ephemeris.planets pass "$detail"
  else
    record ephemeris.planets fail "${(j:; :)bad}; $detail"
  fi
}

# ------------------------------------------------------------------------- catalog.stars
limit_of() { print -r -- "$1" | /usr/bin/sed -nE "s/.*Mag:[[:space:]]*(-?[0-9]+(\.[0-9]+)?)[/,].*/\1/p" | /usr/bin/head -1; }
check_stars() {
  SRV_WAIT=4 srv "SETPROJ EQUAT" "SETRA 3.79" "SETDEC 24.1" "SETFOV 30" REDRAW GETINFOBOX \
    "SAVEIMG BMP $T/wide.bmp 100" > "$T/wide.txt"
  SRV_WAIT=4 srv "SETFOV 3" REDRAW GETINFOBOX "SAVEIMG BMP $T/narrow.bmp 100" \
    "SAVEIMG PNG $E/zoomed-stars.png 90" > "$T/narrow.txt"
  local lw=$(limit_of "$(<"$T/wide.txt")") ln=$(limit_of "$(<"$T/narrow.txt")")
  js bmp "$T/wide.bmp" > "$T/wide.json" || true
  js bmp "$T/narrow.bmp" > "$T/narrow.json" || true
  local sw=$(get "$T/wide.json" point_sources 0) sn=$(get "$T/narrow.json" point_sources 0)
  local w=$(get "$T/wide.json" width 1) h=$(get "$T/wide.json" height 1)
  # Stars per square degree: the field is 30 or 3 degrees wide, h/w of that high.
  local dw=$(( sw / (30.0 * 30.0 * h / w) )) dn=$(( sn / (3.0 * 3.0 * h / w) ))
  local detail=$(printf 'Pleiades field: 30° wide %s stars (limit mag %s, %.2f/deg²), 3° wide %s stars (limit mag %s, %.2f/deg²)' \
    "$sw" "${lw:-?}" "$dw" "$sn" "${ln:-?}" "$dn")
  if [[ -n $lw && -n $ln ]] && (( ln > lw && dn >= 3 * dw && sn >= 50 )); then
    record catalog.stars pass "$detail"
  else
    record catalog.stars fail "$detail (zooming in must raise the limit and the star density at least threefold)"
  fi
}

# ------------------------------------------------------------------------- details.html
DETAILS_THUMB=""
check_details() {
  local before=$(window_count "$PID") since=$(/bin/date '+%Y-%m-%d %H:%M:%S')
  touch "$T/details.marker"
  SRV_WAIT=6 srv "SETPROJ EQUAT" "SEARCH Jupiter" "SETFOV 5" REDRAW IDCENTER > "$T/ident.txt"
  sleep 6
  local info="$P/tmp/info.png" bad=() times=""
  # Before anything here opens the thumbnail: a read after the write moves its access
  # time past its modification time (APFS updates atime when it is not newer).
  [[ -f $info ]] && times=$(t 10 /usr/bin/stat -f '%Fa %Fm' "$info" || true)
  local after=$(window_count "$PID")
  srv GETSELECTEDOBJECT > "$T/selected.txt"
  # Issue #47: AppKit's HTML importer hands <img src> to its sandboxed WebKit helpers,
  # which may not read ~/Library, so the pane shows a "?" box. Any helper touching the
  # thumbnail (a load attempt or a sandbox denial) is that bug: a fixed app reads the
  # file itself and gives the importer no local image. The helpers' own log lines show
  # that the pane's HTML was imported at all. The log tool's own invocation, which
  # quotes this predicate, is excluded.
  local import_log="" logrc=0 attempts="" imported=""
  import_log=$(t 90 /usr/bin/log show --start "$since" --style compact \
    --predicate 'process != "log" AND (eventMessage CONTAINS "/tmp/info.png" OR process == "nsattributedstringagent" OR process BEGINSWITH "com.apple.WebKit")' \
    2>"$T/log.err") || logrc=$?
  print -r -- "$import_log" > "$E/details-import.log"
  attempts=$(print -r -- "$import_log" | /usr/bin/grep -F "/tmp/info.png" || true)
  imported=$(print -r -- "$import_log" | /usr/bin/grep -c -E 'nsattributedstringagent|com\.apple\.WebKit' || true)
  [[ $(<"$T/ident.txt") == *"OK!"* ]] || bad+=("IDCENTER did not identify Jupiter")
  (( after > before )) || bad+=("no Details window appeared ($before -> $after windows)")
  /usr/bin/grep -q "Jupiter" "$T/selected.txt" || bad+=("the selected object is not Jupiter")
  local thumb="missing"
  if [[ -f $info && $info -nt $T/details.marker ]]; then
    cp "$info" "$E/details-thumbnail.png"
    if thumb=$(png_ok "$info" 150); then :; else bad+=("thumbnail picture is blank: $thumb"); fi
  else
    bad+=("Xplanet wrote no fresh thumbnail for the Details pane")
  fi
  if (( logrc != 0 )); then
    bad+=("could not read the unified log to confirm the thumbnail loaded (log show exit $logrc)")
  elif [[ -n $attempts ]]; then
    local n=$(print -r -- "$attempts" | /usr/bin/wc -l | /usr/bin/tr -d ' ')
    local denied=$(print -r -- "$attempts" | /usr/bin/grep -c "deny(" || true)
    local first=$(print -r -- "$attempts" | /usr/bin/grep -m1 -o -E 'Sandbox: [^ ]+ deny\([0-9]+\) [a-z-]+' || print -r -- "${${(f)attempts}[1][1,160]}")
    bad+=("the Details pane handed its thumbnail to AppKit's sandboxed HTML importer, which cannot read ~/Library ($n log line(s), $denied sandbox denial(s), e.g. $first), so the pane shows the missing-image placeholder (issue #47)")
  elif (( imported == 0 )); then
    bad+=("no HTML import was logged after IDCENTER, so the Details pane rendering could not be confirmed")
  elif ! read_after_write "$times"; then
    bad+=("nothing read the thumbnail after Xplanet wrote it (access/modify times $times), so the pane cannot be showing it (issue #47)")
  fi
  DETAILS_THUMB=$([[ ${#bad} -eq 0 ]] && print ok || print "${(j:; :)bad}")
  local detail="IDCENTER on Jupiter opened the Details window ($before -> $after windows); data for $(/usr/bin/grep -o 'Jupiter' "$T/selected.txt" | /usr/bin/head -1); Xplanet thumbnail $thumb; the pane's HTML was imported ($imported helper log lines), no AppKit helper was refused the thumbnail, and the thumbnail was read after Xplanet wrote it. Links, selection and scrolling need input events and are not driven"
  if (( ${#bad} == 0 )); then record details.html pass "$detail"
  else record details.html fail "${(j:; :)bad}"; fi
}

# ------------------------------------------------------------------------- xplanet.planet_image
# read_after_write "<atime> <mtime>" (seconds.nanoseconds): true when the file was
# read after it was last written. Compared as integers; doubles lose the nanoseconds.
read_after_write() {
  local a=${1%% *} m=${1##* }
  [[ $a == <->.<-> && $m == <->.<-> ]] || return 1
  local as=${a%.*} an=${a#*.} ms=${m%.*} mn=${m#*.}
  an=${(r:9::0:)an} mn=${(r:9::0:)mn}
  (( as > ms || (as == ms && 10#$an > 10#$mn) ))
}

# The Jupiter view is a dark sky with Jupiter's disc in the centre and its moons
# beside it, so a sampled "is it blank" test misses it. Convert the picture to BMP
# with sips and require a lit disc at the centre.
planet_ok() {  # planet_ok <png>; prints a summary, status via return code
  local f=$T/planet.json bmp=$T/planet.bmp
  rm -f "$bmp"
  t 30 /usr/bin/sips -s format bmp "$1" --out "$bmp" >/dev/null 2>&1 || { print "sips could not convert the picture"; return 1; }
  js centre "$bmp" 60 > "$f" || true
  local w=$(get "$f" width 0) h=$(get "$f" height 0) area=$(get "$f" brightest.area 0)
  local peak=$(get "$f" brightest.peak 0) off=$(get "$f" brightest.offset 999)
  local around=$(get "$f" sources 0)
  print -r -- "${w}x${h} px, centre disc of $area px with peak $peak at $off px from the centre, $around source(s) within 60 px"
  (( w >= 200 && area >= 9 && peak >= 100 && off <= 10 ))
}

check_planet_image() {
  local before=$(window_count "$PID") pic="$P/tmp/info2.png" bad=() summary="missing"
  touch "$T/planetinfo.marker"
  srv "PLANETINFO 6" > "$T/planetinfo.txt"
  local i ok=1
  for i in {1..20}; do
    sleep 2
    if [[ -f $pic && $pic -nt $T/planetinfo.marker ]]; then
      if summary=$(planet_ok "$pic"); then ok=0; break; fi
    fi
  done
  local after=$(window_count "$PID")
  (( after > before )) || bad+=("the Solar System Information window did not open ($before -> $after windows)")
  if [[ -f $pic && $pic -nt $T/planetinfo.marker ]]; then
    cp "$pic" "$E/solar-system-jupiter.png"
    (( ok == 0 )) || bad+=("the Jupiter picture showed no planet disc within 40s: $summary")
  else
    bad+=("Xplanet wrote no picture for View > Solar System Information > Jupiter")
  fi
  [[ $DETAILS_THUMB == ok ]] || bad+=("Details pane thumbnail: $DETAILS_THUMB")
  srv "PLANETINFO OFF" > /dev/null
  if (( ${#bad} == 0 )); then
    record xplanet.planet_image pass "Solar System Information > Jupiter rendered by Xplanet ($summary); the Details pane thumbnail loaded"
  else
    record xplanet.planet_image fail "${(j:; :)bad}"
  fi
}

# ------------------------------------------------------------------------- network.https_download
# Celeste's own "DSS 1" server (ESO's DSS archive) over HTTPS. Used only when SkyView,
# the default server, answers with an error, so a SkyView outage does not hide whether
# the app downloads over HTTPS. The report names the server that answered.
DSS_MIRROR='https://archive.eso.org/dss/dss/image?ra=$RAH+$RAM+$RAS&dec=+$DED+$DEM+$DES&equinox=J2000&x=$XSZ&y=$YSZ&Sky-Survey=DSS1&mime-type=display/gz-fits'

fits_ok() { [[ -s $1 && $(t 5 /usr/bin/head -c 6 "$1") == SIMPLE ]]; }

# Asks the running app for the DSS image of M 42 up to three times. Sets REFUSALS to
# the server's error answers and WHY to the last one; returns 0 once a FITS arrives.
pdss_m42() {
  local fit="$P/pictures/\$temp.fit" attempt i
  REFUSALS=() WHY=""
  for attempt in 1 2 3; do
    rm -f "$fit" "$fit.gz" "$fit.txt"
    SRV_WAIT=4 srv "SETPROJ EQUAT" "SEARCH M42" "SETFOV 0.25" REDRAW PDSS > "$T/pdss.txt"
    for i in {1..120}; do
      fits_ok "$fit" && break
      [[ -f "$fit.txt" ]] && break
      sleep 1
    done
    sleep 2
    fits_ok "$fit" && return 0
    WHY=$( [[ -f "$fit.txt" ]] && t 5 /usr/bin/head -c 400 "$fit.txt" | /usr/bin/tr '\n' ' ' )
    [[ -n $WHY ]] || return 1  # no answer at all within 120s: do not wait again
    REFUSALS+=("attempt $attempt: ${WHY[1,160]}")
    (( attempt < 3 )) && sleep 15
  done
  return 1
}

check_https() {
  # SkyView sometimes answers "Too Many Processes" or "500 Internal Server Error";
  # that is the server, not the app, so a refused request is retried twice and then
  # the same download is made from the ESO mirror before the check fails.
  local fit="$P/pictures/\$temp.fit" server="SkyView DSS over HTTPS (the default server)"
  local skyview=() rc=0
  if ! pdss_m42 && (( ${#REFUSALS} > 0 )); then
    skyview=("${REFUSALS[@]}")
    log "SkyView refused every attempt; retrying from the ESO DSS mirror"
    stop_app
    seed_profile "$DSS_MIRROR"
    start_app || rc=$?
    (( rc == 2 )) && blocked "$DIALOG" "$(/bin/date '+%Y-%m-%d %H:%M:%S')"
    if (( rc != 0 )); then
      record network.https_download fail "SkyView refused (${(j:; :)skyview}) and the app did not restart with the ESO mirror configured$(server_note)"
      return
    fi
    PID=$(app_pid)
    server="the ESO DSS mirror over HTTPS (SkyView refused: ${(j:; :)skyview})"
    pdss_m42 || true
  fi
  if fits_ok "$fit"; then
    js fits "$fit" 83.8221 -5.3911 > "$T/fits.json" || true
    local sep=$(get "$T/fits.json" offset_degrees 99)
    local detail="$server: $(get "$T/fits.json" bytes 0) byte FITS, $(get "$T/fits.json" NAXIS1 ?)x$(get "$T/fits.json" NAXIS2 ?) px centred ${sep}° from M 42${REFUSALS:+ (after the server refused: ${(j:; :)REFUSALS})}"
    if (( sep <= 0.2 )); then record network.https_download pass "$detail"
    else record network.https_download fail "$detail (expected the M 42 field)"; fi
  else
    record network.https_download fail "no DSS FITS image arrived${skyview:+; SkyView refused: ${(j:; :)skyview}}${REFUSALS:+; the server refused: ${(j:; :)REFUSALS}}${WHY:+; last answer: $WHY}"
  fi
}

# ------------------------------------------------------------------------- telescope
check_telescope() {
  local before=$(window_count "$PID")
  srv CONNECTTELESCOPE > "$T/telescope.txt"
  sleep 5
  local after=$(window_count "$PID") alive=$(app_pid) answer=$(srv GETFOV)
  if [[ -n $alive && $answer == *"OK!"* ]] && (( after > before )); then
    record telescope.indi_or_ascom_dialog pass "Telescope > Connect opened the telescope settings window ($before -> $after windows); the app kept answering"
  else
    record telescope.indi_or_ascom_dialog fail "telescope settings: windows $before -> $after, app $([[ -n $alive ]] && print running || print exited), server $([[ $answer == *OK!* ]] && print answers || print silent)"
  fi
}

# ------------------------------------------------------------------------- dss.html_dialog
check_dss_dialog() {
  # A DSS server that refuses the connection makes the app show its HTML status
  # dialog; restart with that server configured so the real one is not involved.
  stop_app
  seed_profile 'https://127.0.0.1:9/dss?ra=$RAF&dec=$DEF&fov=$FOVF'
  local since=$(/bin/date '+%Y-%m-%d %H:%M:%S') rc=0
  start_app || rc=$?
  (( rc == 2 )) && blocked "$DIALOG" "$since"
  if (( rc != 0 )); then
    record dss.html_dialog fail "the app did not restart with the unreachable DSS server configured$(server_note)"
    return
  fi
  PID=$(app_pid)
  local before=$(window_count "$PID") crashes_before=$(crash_list)
  rm -f "$P/pictures/\$temp.fit" "$P/pictures/\$temp.fit.txt"
  local txt="$P/pictures/\$temp.fit.txt"
  SRV_WAIT=4 srv "SETPROJ EQUAT" "SEARCH M42" "SETFOV 0.25" REDRAW PDSS > "$T/pdss2.txt"
  local i
  for i in {1..60}; do [[ -s $txt ]] && break; sleep 1; done
  sleep 4
  local after=$(window_count "$PID") alive=$(app_pid) answer=$(srv GETFOV)
  local crashes=$(crash_list | /usr/bin/comm -13 <(print -r -- "$crashes_before") - | /usr/bin/grep -i -e "^$EXE" -e "^${APP:t:r}" || true)
  [[ -s $txt ]] && cp "$txt" "$E/dss-status.html"
  local html=$( [[ -s $txt ]] && /usr/bin/grep -c -i '<p>\|<html\|<b>\|<br' "$txt" || print 0)
  local detail="DSS request to an unreachable HTTPS server: status page $( [[ -s $txt ]] && print "$(/usr/bin/wc -c < "$txt" | /usr/bin/tr -d ' ') bytes with $html HTML lines" || print missing), windows $before -> $after, app $([[ -n $alive && $answer == *OK!* ]] && print "still answering" || print "not answering")${crashes:+, new reports: ${(j:, :)${(f)crashes}}}"
  if [[ -s $txt && -n $alive && $answer == *"OK!"* && -z $crashes ]] && (( html > 0 && after > before )); then
    record dss.html_dialog pass "$detail"
  else
    record dss.html_dialog fail "$detail"
  fi
}

# ------------------------------------------------------------------------- launch.varobs
check_varobs() {
  t 20 /usr/bin/pkill -x "$VAROBS_EXE" || true
  if [[ ! -d $VAROBS ]]; then record launch.varobs fail "$VAROBS is missing"; return; fi
  t 30 /usr/bin/open -n "$VAROBS" || true
  local i vpid=""
  for i in {1..30}; do vpid=$(t 5 /usr/bin/pgrep -n -x "$VAROBS_EXE" || true); [[ -n $vpid ]] && break; sleep 1; done
  sleep 10
  local still=$(t 5 /usr/bin/pgrep -n -x "$VAROBS_EXE" || true) windows=0
  [[ -n $still ]] && windows=$(window_count "$still")
  t 20 /usr/bin/pkill -x "$VAROBS_EXE" || true
  if [[ -n $vpid && $vpid == "$still" ]] && (( windows >= 1 )); then
    record launch.varobs pass "${VAROBS:t} (the Tools > Variable star observation helper) opened $windows window(s) and ran for 10s"
  else
    record launch.varobs fail "${VAROBS:t}: process ${vpid:-never started}${still:+, still running} with $windows window(s) after 10s"
  fi
}

for step in check_render check_planets check_stars check_details check_planet_image \
  check_https check_telescope check_dss_dialog check_varobs; do
  if (( $(left) < 60 )); then log "budget exhausted before $step"; break; fi
  since=$(/bin/date '+%Y-%m-%d %H:%M:%S')
  DIALOG=$(dialog_scan)
  if [[ -n $DIALOG ]]; then sleep 3; [[ $(dialog_scan) == "$DIALOG" ]] && blocked "$DIALOG" "$since"; fi
  log "start $step"
  $step || log "$step returned $?"
done
DIALOG=$(dialog_scan)
if [[ -n $DIALOG ]]; then log "a system prompt was on screen after the last check: $DIALOG"; fi
