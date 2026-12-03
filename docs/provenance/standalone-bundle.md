<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 Celeste contributors -->
# Standalone macOS application bundle

Celeste locates its bundled data through the executable's application bundle,
so it can launch from any installation directory. VarObs uses the enclosing
Celeste bundle for shared resources and finds the main executable there.
Dynamic libraries load from Frameworks, and the app finds VarObs and Xplanet
in Helpers. The directory-based layout remains available to historical
packages and build tools.

The changes extend the [startup behavior](startup-behavior.md) and
[offline documentation](reviewed-offline-docs.md) paths without changing the
ownership of preferences and writable catalogs. Those files remain in the
private profile under Application Support.

## Milky Way default in Celeste 1.0.1

The post-4.3-5065 fork edit record for `skychart/pu_main.pas` also covers
turning off Milky Way Line mode in new default charts. The prior reviewed
blob was `d8627c2ec985ba92b7de15837cb832f2f976a21d`. Explicit saved chart
preferences still override the default. [Issue #27](https://github.com/pu-shd/celeste/issues/27)

## macOS appearance

Celeste Settings offers **Light**, **Dark**, and **Auto**. Auto follows macOS
and is the default for a profile with no saved choice. The app preserves
explicit choices from the earlier appearance checkbox. Celeste observes
AppKit's effective appearance, refreshes
Lazarus colors, and swaps the toolbar and menu image lists. The script toolbox
updates its image lists through `Tf_script.ImageNormal`. The prior blobs were
`bee6a19199dbbf5ebe3ed8d627232b07a19c91b6` for `pu_main.pas` and
`4cf87f121203ca718949e14af1de665c8584c96d` for `fu_script.pas`.
[Previous macOS toolbar work](https://github.com/pu-shd/celeste/pull/23)
