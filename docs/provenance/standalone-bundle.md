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
