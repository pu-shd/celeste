#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
set -euo pipefail
cd "$(dirname "$0")/.."
project_root="$PWD"
: "${CELESTE_LAZARUS:?CELESTE_LAZARUS is required}"
: "${CELESTE_FPC:?CELESTE_FPC is required}"
case "$(uname -s)" in
  Linux)
    [ -f /.dockerenv ] && [ "${CELESTE_COMPILE_CONTAINER:-}" = 1 ] && \
      [ "$(uname -m)" = aarch64 ] || {
        echo "FAILED: isolated Linux AArch64 compile container required" >&2; exit 1;
      }
    target=aarch64-linux
    widget=gtk2
    ;;
  Darwin)
    [ "$(uname -m)" = arm64 ] && \
      [ "$(/usr/sbin/sysctl -n kern.hv_vmm_present)" = 1 ] || {
        echo "FAILED: Apple Silicon build VM required" >&2; exit 1;
      }
    target=aarch64-darwin
    widget=cocoa
    ;;
  *) echo "FAILED: unsupported test platform" >&2; exit 1 ;;
esac
compiler="$CELESTE_FPC"
[ -x "$compiler" ] && [ "$("$compiler" -iV)" = 3.2.3 ] && \
  [ "$("$compiler" -iTP)" = aarch64 ] || {
    echo "FAILED: pinned native FPC 3.2.3 required" >&2; exit 1;
  }
test_root="$project_root/build/about-credit"
mkdir -p "$test_root/units" "$test_root/cache"
binary_root="$test_root"
if [ "$widget" = cocoa ]; then
  binary_root="$test_root/MacOS"
  mkdir -p "$binary_root" "$test_root/Frameworks"
  "$project_root/scripts/copy-openssl.sh" "$test_root/Frameworks"
fi
flags=(-MObjFPC -Sh -O- -CX -XX -Xs -vewni -l -dLCL "-dLCL$widget"
  "-Fu$test_root/units" "-Fu$project_root/tests/ephemeris"
  "-Fu$CELESTE_LAZARUS/lcl/units/$target/$widget"
  "-Fu$CELESTE_LAZARUS/ideintf/units/$target/$widget"
  "-Fu$project_root/skychart/units/$target-$widget" "-Fu$project_root/skychart"
  "-FU$test_root/units" "-FE$binary_root")
while IFS= read -r -d '' directory; do
  flags+=("-Fu$directory")
done < <(find "$CELESTE_LAZARUS" "$project_root/skychart/component" \
  "$project_root/skychart/library/catalog" -type d \
  \( -name "$target" -o -name "$target-$widget" -o -path "*/$target/$widget" \) -print0)
if [ "$widget" = cocoa ]; then
  flags+=(-k-macos_version_min -k11.0 -k-framework -kCocoa -k-weak_framework -kUserNotifications -k-rpath -k@executable_path/../Frameworks -Xm)
fi
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/vectors.pas
if [ "$widget" = gtk2 ]; then
  timeout --kill-after=10s 60s xvfb-run -a "$binary_root/vectors"
else
  "$binary_root/vectors"
fi
echo "OK: required Pascal Script credit visible in actual About form"

"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/branding.pas
if [ "$widget" = gtk2 ]; then
  timeout --kill-after=10s 60s xvfb-run -a "$binary_root/branding"
else
  "$binary_root/branding"
fi
echo "OK: canonical product and upstream attribution visible in actual About form"

"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/argv-child.pas
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/launch.pas
if [ "$widget" = gtk2 ]; then
  timeout --kill-after=10s 60s xvfb-run -a "$binary_root/launch" "$test_root/companion-routes" "$binary_root/argv-child"
else
  "$binary_root/launch" "$test_root/companion-routes" "$binary_root/argv-child"
fi
echo "OK: companion executable paths and arguments preserve spaces without a shell"

# Celeste starts itself again after a restart-only setting from any install path.
rm -rf -- "$test_root/restart-run"
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/restart-child.pas
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/restart.pas
if [ "$widget" = gtk2 ]; then
  timeout --kill-after=10s 60s xvfb-run -a "$binary_root/restart" "$test_root/restart-run" "$binary_root/restart-child"
else
  "$binary_root/restart" "$test_root/restart-run" "$binary_root/restart-child"
fi | grep -Ex "PASS: [0-9]+ restart checks"
echo "OK: Celeste restarts from a path with spaces without a shell"

# Setup pages that macOS Settings took over are hidden, not removed.
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/setup-pages.pas
if [ "$widget" = gtk2 ]; then
  timeout --kill-after=10s 60s xvfb-run -a "$binary_root/setup-pages"
else
  "$binary_root/setup-pages"
fi | grep -Ex "PASS: [0-9]+ setup page checks"
echo "OK: hidden Setup pages keep the tree's navigation on shown pages"

rm -rf -- "$test_root/network-help"
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/network.pas
if [ "$widget" = gtk2 ]; then
  timeout --kill-after=10s 60s xvfb-run -a "$binary_root/network" "$test_root/network-help"
else
  "$binary_root/network" "$test_root/network-help"
fi
echo "OK: canonical native download user agent and online/offline help destinations"

rm -rf -- "$test_root/profile-import"
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/profileimport/profile-vectors.pas
"$binary_root/profile-vectors" "$test_root/profile-import"
echo "OK: native profile accept/decline, path migration and original-file preservation"

"$compiler" "${flags[@]}" -Cr -Co -Ci tests/profileimport/profile-driver.pas
echo "OK: profile import driver compiled for isolated native acceptance checks"

rm -rf -- "$test_root/bundle-layout-fixture"
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/bundle/bundle-layout.pas
"$binary_root/bundle-layout" "$test_root/bundle-layout-fixture"


"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/versioning.pas
"$binary_root/versioning"
echo "OK: product version, bundle version and upstream source identity are distinct"

# Error alerts copy a diagnostic report: versions, the problem, recent events,
# no home path; the always-on log stays small and never raises.
rm -rf -- "$test_root/diagnostics-fixture"
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/diagnostics.pas
# Print the program's own lines on failure, which name the failed check.
diagnostics_out=$("$binary_root/diagnostics" "$test_root/diagnostics-fixture") || {
  echo "$diagnostics_out" >&2; exit 1; }
echo "$diagnostics_out" | grep -Ex "PASS: [0-9]+ diagnostics checks"
echo "OK: diagnostic log and report"

# The Update menu's downloads say their progress plainly and join element
# files as upstream does.
rm -rf -- "$test_root/data-updates-fixture"
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/data-updates.pas
data_out=$("$binary_root/data-updates" "$test_root/data-updates-fixture") || {
  echo "$data_out" >&2; exit 1; }
echo "$data_out" | grep -Ex "PASS: [0-9]+ data update checks"
echo "OK: data update progress and files"

# Comet and asteroid updates fall back to NASA/JPL's Small-Body Database;
# its conversion matches the reviewed comet converter and the MPCORB columns.
rm -rf -- "$test_root/sbdb-fixture"
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/sbdb-elements.pas
sbdb_out=$("$binary_root/sbdb-elements" "$project_root" "$test_root/sbdb-fixture") || {
  echo "$sbdb_out" >&2; exit 1; }
echo "$sbdb_out" | grep -Ex "PASS: [0-9]+ SBDB element checks"
echo "OK: NASA/JPL comet and asteroid elements"

# Update > Delta T checks each file before it replaces the one in use and
# falls back to IERS, IANA and USNO; derived Delta T matches the bundled table.
rm -rf -- "$test_root/time-data-fixture"
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/time-data.pas
time_out=$("$binary_root/time-data" "$project_root" "$test_root/time-data-fixture") || {
  echo "$time_out" >&2; exit 1; }
echo "$time_out" | grep -Ex "PASS: [0-9]+ time data checks"
echo "OK: leap seconds, Earth orientation and Delta T files"

# Toolbars wrap their buttons onto extra rows instead of cutting them off.
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/toolbar-rows.pas
if [ "$widget" = gtk2 ]; then
  timeout --kill-after=10s 60s xvfb-run -a "$binary_root/toolbar-rows" | grep -Fx "PASS: 6 toolbar row and column checks"
else
  "$binary_root/toolbar-rows" | grep -Fx "PASS: 6 toolbar row and column checks"
fi
# The toolbar editor keeps the saved order when a bar wraps.
"$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/toolbar-layout.pas
if [ "$widget" = gtk2 ]; then
  timeout --kill-after=10s 60s xvfb-run -a "$binary_root/toolbar-layout" | grep -Fx "PASS: 6 toolbar layout checks"
else
  "$binary_root/toolbar-layout" | grep -Fx "PASS: 6 toolbar layout checks"
fi

if [ "$widget" = cocoa ]; then
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/toolbar-tooltips.pas
  "$binary_root/toolbar-tooltips"
  xcrun --sdk macosx swift-format lint --strict --configuration '{"indentation":{"spaces":4}}' \
    "$project_root/skychart/macos/Settings.swift" "$project_root/skychart/macos/Symbols.swift" \
    "$project_root/skychart/macos/Toolbar.swift" "$project_root/tests/icons/ToolbarModelTests.swift" \
    "$project_root/skychart/macos/SymbolMap.swift" "$project_root/tests/icons/SymbolImagesTests.swift" \
    "$project_root/skychart/macos/ChartTabs.swift" "$project_root/skychart/macos/WindowToolbar.swift" \
    "$project_root/skychart/macos/ExtraTools.swift" "$project_root/skychart/macos/ToolbarPalette.swift" \
    "$project_root/skychart/macos/ChartPrint.swift" "$project_root/skychart/macos/AdvancedSearch.swift" \
    "$project_root/skychart/macos/NativeSetup.swift" "$project_root/skychart/macos/SetupDateTime.swift" \
    "$project_root/skychart/macos/SetupObservatory.swift" "$project_root/skychart/macos/SetupChart.swift" \
    "$project_root/skychart/macos/SetupCatalog.swift" "$project_root/skychart/macos/SetupSolarSystem.swift" \
    "$project_root/skychart/macos/SetupDisplay.swift" "$project_root/skychart/macos/SetupPictures.swift" \
    "$project_root/skychart/macos/SetupUpdate.swift" \
    "$project_root/skychart/macos/SetupTelescope.swift" \
    "$project_root/skychart/macos/SetupTelescopeConnection.swift" \
    "$project_root/skychart/macos/SetupServer.swift" \
    "$project_root/skychart/macos/PlanetInfoSidebar.swift" \
    "$project_root/skychart/macos/ManageCatalogs.swift" \
    "$project_root/skychart/macos/UpdateProgress.swift" \
    "$project_root/skychart/macos/ClockFace.swift" \
    "$project_root/skychart/macos/ChartStatus.swift" \
    "$project_root/tools/icons/render_symbols.swift" "$project_root/tools/icons/rasterize_svg.swift"
  xcrun --sdk macosx swiftc -swift-version 5 -target arm64-apple-macosx11.0 -parse-as-library \
    "$project_root/skychart/macos/Symbols.swift" "$project_root/skychart/macos/SymbolMap.swift" \
    "$project_root/skychart/macos/CustomSymbols.swift" \
    "$project_root/tests/icons/SymbolImagesTests.swift" -o "$binary_root/symbol-images"
  "$binary_root/symbol-images"
  xcrun --sdk macosx swiftc -swift-version 5 -target arm64-apple-macosx11.0 -parse-as-library \
    "$project_root/skychart/macos/Toolbar.swift" "$project_root/tests/icons/ToolbarModelTests.swift" \
    -o "$binary_root/toolbar-model"
  "$binary_root/toolbar-model"
  swift_settings_object="$project_root/skychart/units/$target-$widget/celeste_settings.o"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/mac-appearance.pas
  "$binary_root/mac-appearance"
  # Reuse the application's Pascal units without the Swift object, as other native tools do.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/swift-settings-fallback.pas
  "$binary_root/swift-settings-fallback"
  # The PNG theme stays without the Swift renderer; with it, mapped and traced icons replace it.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/sf-symbols.pas
  "$binary_root/sf-symbols" | grep -Fx "PASS: without the Swift renderer every PNG icon stays"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/sf-symbols.pas
  "$binary_root/sf-symbols" |
    grep -Fx "PASS: mapped and custom icons become symbols at 1x and 2x; others keep PNG"
  # Toolbar buttons keep the Lazarus states without Swift; with it, SwiftUI's states.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/toolbar-states.pas
  "$binary_root/toolbar-states" |
    grep -Fx "PASS: without the Swift renderer toolbar buttons keep the Lazarus states"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/toolbar-states.pas
  "$binary_root/toolbar-states" |
    grep -Ex "PASS: [0-9]+ toolbar button state checks with SF Symbols"
  # General settings: native shortcuts and the save prompt.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/general-settings.pas
  "$binary_root/general-settings" | grep -Ex "PASS: [0-9]+ general settings checks"
  # Settings > Data and the proxy copy back and save only their own fields.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/data-settings.pas
  "$binary_root/data-settings" | grep -Ex "PASS: [0-9]+ data settings checks"
  # Window Help buttons are hidden; the Help menu reaches the manual.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/help-buttons.pas
  "$binary_root/help-buttons" | grep -Ex "PASS: [0-9]+ help button checks"
  # Setup windows apply each change as it is made, without OK, Apply or Cancel.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/live-settings.pas
  "$binary_root/live-settings" | grep -Ex "PASS: [0-9]+ live settings checks"
  # The macOS status bar shows each two-line message on one line.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/status-line.pas
  "$binary_root/status-line" | grep -Ex "PASS: [0-9]+ status line checks"
  # Command-W closes the front window, not the chart, when Settings is in front.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/close-key.pas
  "$binary_root/close-key" | grep -Ex "PASS: [0-9]+ close key checks"
  # Without Swift the Pascal toolbar controls stay; with it, SwiftUI controls replace them.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/swift-toolbar.pas
  "$binary_root/swift-toolbar" |
    grep -Fx "PASS: without the Swift object the Pascal toolbar controls stay"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/swift-toolbar.pas
  "$binary_root/swift-toolbar" |
    grep -Fx "PASS: SwiftUI toolbar controls stay attached and reach Pascal"
  # The main bar becomes a native window toolbar; without Swift it stays a Lazarus bar.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/window-toolbar.pas
  "$binary_root/window-toolbar" |
    grep -Fx "PASS: without the Swift object the main bar stays a Lazarus bar"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/window-toolbar.pas
  "$binary_root/window-toolbar" | grep -Ex "PASS: [0-9]+ window toolbar checks"
  # Extra Tools (the object, left and right bars) get a native customization sheet.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/extra-tools.pas
  "$binary_root/extra-tools" |
    grep -Fx "PASS: without the Swift object the Toolbar Editor edits Extra Tools"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/extra-tools.pas
  "$binary_root/extra-tools" | grep -Ex "PASS: [0-9]+ extra tools checks"
  # Charts use macOS window tabs; without Swift the chart windows stay untabbed.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/chart-tabs.pas
  "$binary_root/chart-tabs" | grep -Fx "PASS: without the Swift object chart windows stay untabbed"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/chart-tabs.pas
  "$binary_root/chart-tabs" | grep -Ex "PASS: [0-9]+ chart tab checks"
  # File > Print uses the macOS print panel; without Swift, Celeste's own Print window stays.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/chart-print.pas
  "$binary_root/chart-print" | grep -Fx "PASS: without the Swift object Celeste keeps its Print window"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/chart-print.pas
  "$binary_root/chart-print" | grep -Ex "PASS: [0-9]+ chart print checks"
  # Setup > Date / time is laid out with SwiftUI; without Swift, the Lazarus page stays.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/native-setup.pas
  "$binary_root/native-setup" | grep -Fx "PASS: without the Swift object Setup windows keep their Lazarus pages"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/native-setup.pas
  "$binary_root/native-setup" | grep -Ex "PASS: [0-9]+ native setup checks"
  # The calendar's graph height is set in Date, Time, & Calendar on macOS.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/calendar-setting.pas
  "$binary_root/calendar-setting" | grep -Ex "PASS: [0-9]+ calendar setting checks"
  # Connect automatically on startup is offered only for a telescope that connected.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/telescope-autoconnect.pas
  "$binary_root/telescope-autoconnect" | grep -Ex "PASS: [0-9]+ telescope autoconnect checks"
  # The Telescope menu offers only what the telescope can do now.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/telescope-menu.pas
  "$binary_root/telescope-menu" | grep -Ex "PASS: [0-9]+ telescope menu checks"
  # View > TCP/IP Server is the server's own window, offered while it is on.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/server-window.pas
  "$binary_root/server-window" | grep -Ex "PASS: [0-9]+ server window checks"
  # Edit > Advanced search is a native Find panel; without Swift, the search window stays.
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/search-panel.pas
  "$binary_root/search-panel" | grep -Fx "PASS: without the Swift object Celeste keeps its search window"
  "$project_root/scripts/swift-settings.sh" link "$swift_settings_object" \
    "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/search-panel.pas
  "$binary_root/search-panel" | grep -Ex "PASS: [0-9]+ search panel checks"
  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/bundle-icons.pas
  if "$binary_root/bundle-icons" --without-restore >"$test_root/icon-without-restore.log" 2>&1; then
    echo "FAILED: missing bundle icon restoration must fail" >&2
    exit 1
  fi
  grep -Fx "FAILED: embedded icon was cleared" "$test_root/icon-without-restore.log"
  "$binary_root/bundle-icons" >"$test_root/icon-restored.log" 2>&1
  cat "$test_root/icon-restored.log"
  grep -Fx "PASS: 4 Cocoa bundle icon restoration checks" "$test_root/icon-restored.log"
  echo "OK: Cocoa restores the native bundle icon after the embedded MAINICON override"
fi
