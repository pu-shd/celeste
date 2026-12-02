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
