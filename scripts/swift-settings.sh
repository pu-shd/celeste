#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "Usage: $0 build <object> | link <object> <fpc> [compiler arguments]" >&2
  exit 2
fi
mode="$1"
object="$2"
shift 2
case "$mode" in
  build)
    project_root="$(cd "$(dirname "$0")/.." && pwd)"
    mkdir -p "$(dirname "$object")"
    temporary="$(mktemp -d "$(dirname "$object")/.swift-settings.XXXXXXXX")"
    trap 'rm -rf -- "$temporary"' EXIT
    # One whole-module object holds Settings, the toolbar controls, the SF Symbols renderer,
    # the chart window tabs, chart printing and the Advanced Search panel.
    # The build VM's toolchain has no SwiftUI macro plugins, so macro-based attributes
    # such as @State fail there even though Xcode builds them; keep view state on the
    # settings model (tests/compliance/test_swift_toolchain.py checks this).
    xcrun --sdk macosx swiftc -swift-version 5 -target arm64-apple-macosx11.0 \
      -module-name CelesteSettings -parse-as-library -O -wmo -emit-object \
      "$project_root/skychart/macos/Settings.swift" \
      "$project_root/skychart/macos/Toolbar.swift" \
      "$project_root/skychart/macos/Symbols.swift" \
      "$project_root/skychart/macos/SymbolMap.swift" \
      "$project_root/skychart/macos/CustomSymbols.swift" \
      "$project_root/skychart/macos/ChartTabs.swift" \
      "$project_root/skychart/macos/WindowToolbar.swift" \
      "$project_root/skychart/macos/ExtraTools.swift" \
      "$project_root/skychart/macos/ToolbarPalette.swift" \
      "$project_root/skychart/macos/ChartPrint.swift" \
      "$project_root/skychart/macos/AdvancedSearch.swift" \
      "$project_root/skychart/macos/NativeSetup.swift" \
      "$project_root/skychart/macos/SetupDateTime.swift" \
      "$project_root/skychart/macos/SetupObservatory.swift" \
      "$project_root/skychart/macos/SetupChart.swift" \
      "$project_root/skychart/macos/SetupCatalog.swift" \
      "$project_root/skychart/macos/SetupSolarSystem.swift" \
      "$project_root/skychart/macos/SetupDisplay.swift" \
      "$project_root/skychart/macos/SetupPictures.swift" \
      "$project_root/skychart/macos/SetupUpdate.swift" \
      "$project_root/skychart/macos/SetupTelescope.swift" \
      "$project_root/skychart/macos/SetupTelescopeConnection.swift" \
      "$project_root/skychart/macos/SetupServer.swift" \
      "$project_root/skychart/macos/PlanetInfoSidebar.swift" \
      "$project_root/skychart/macos/ManageCatalogs.swift" \
      "$project_root/skychart/macos/UpdateProgress.swift" \
      "$project_root/skychart/macos/ClockFace.swift" \
      "$project_root/skychart/macos/ChartStatus.swift" -o "$temporary/settings.o"
    mv -- "$temporary/settings.o" "$object"
    ;;
  link)
    [ "$#" -gt 0 ] && [ -f "$object" ] || {
      echo "A compiler and the built Swift Settings object are required." >&2
      exit 2
    }
    compiler="$1"
    shift
    sdk="$(xcrun --sdk macosx --show-sdk-path)"
    swift="$(xcrun --sdk macosx --find swiftc)"
    swift_lib="$(dirname "$swift")/../lib/swift/macosx"
    clang_resources="$(xcrun --sdk macosx clang -print-resource-dir)"
    # Match swiftc's runtime and compatibility libraries for macOS 11.
    exec "$compiler" "-k$object" \
      "-k-L$sdk/usr/lib/swift" "-k-L$swift_lib" -k-rpath -k/usr/lib/swift \
      -k-force_load "-k$swift_lib/libswiftCompatibilityConcurrency.a" \
      -k-force_load "-k$swift_lib/libswiftCompatibility56.a" \
      "-k$swift_lib/libswiftCompatibilityPacks.a" \
      "-k$clang_resources/lib/darwin/libclang_rt.osx.a" "$@"
    ;;
  *)
    echo "Unknown Swift Settings build step: $mode" >&2
    exit 2
    ;;
esac
