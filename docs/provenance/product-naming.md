<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Product and companion identity (T12.1)

cu_branding.pas owns the product and companion display names, bundle names,
executable names and bundle IDs. Callers refer to these definitions. The main
program bootstrap and window, catalog generator and VarObs all use that unit.
MacOS companion routes use the same bundle/executable definitions. Internal
compiler program/unit names, scientific formats and diagnostic component names
remain stable to keep upstream merges small. Original copyright/license notices,
CHANGES and original translation files are unchanged. The cdc.lpr grant witness
hash covers its original license notice; that exact notice remains unchanged.

Static caller regressions and real native missing-constant compilation failures
were recorded before the changes. Twenty isolated macOS ARM64 identity vectors
pass, including all bundle/executable names and distinct companions. The VarObs
menu now uses the existing Unix argv launcher rather than a shell command; new
native vectors exercise executable paths and arguments containing spaces and
literal shell syntax. The original launcher implementation is unchanged.

Packaging must consume the Pascal constants as data, export the compiled catgen
binary, rename installed apps/executables and set all three canonical IDs before
recording the candidate manifest. That integration, exact-head fork/packaging
CI and the full normal VM/native gate remain required. This source draft does
not claim final product acceptance. Private directory/import, broader network
identity and release versioning are separate tasks. Icon drafts remain review
assets only and are not installed by this change.
