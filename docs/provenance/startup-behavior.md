<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 Celeste contributors -->
# Celeste startup defaults and splash screen

To enable chart automation, select **Use TCP/IP Server** in system settings.
Then restart Celeste. The default address is local to the Mac. Celeste keeps
the saved address and port when it imports an older profile. Enable the server
once in Celeste to use it with that profile.

New charts show planets as proportional symbols. Select planet images in
chart display settings to use Xplanet. Celeste checks its version on demand and
reuses a successful result. Imported profiles keep their planet display setting.

The splash shows the app name and version from the branding unit. It credits
SkyChart / Cartes du Ciel, Patrick Chevalley and contributors. The form's license
metadata is in `skychart/pu_splash.lfm.license`. The paired unit carries its
original GPL-2.0-or-later notice.

The [prior repository naming record](project-name-history.md) and
[offline documentation review](reviewed-offline-docs.md) record the earlier
changes to `pu_main.pas`.
