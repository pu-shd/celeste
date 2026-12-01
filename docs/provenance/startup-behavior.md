<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 Celeste contributors -->
# Celeste startup defaults and splash screen

The chart automation TCP/IP server requires an explicit opt-in. To use it,
check **Use TCP/IP Server** in the system settings and restart Celeste. The
default endpoint is local to the machine. Profiles from earlier releases and
SkyChart carry an ambiguous setting because those versions started the listener
by default. Enable it once in Celeste if an existing workflow depends on it.
The saved address and port are available when enabling it.

New charts use proportional planet symbols. Planet images are still available
in the chart display settings. The shared Xplanet version check runs when a
rendering path needs it. Successful results are reused within the process.
Existing planet display settings are carried forward.

The startup splash uses the application name and version from the branding
unit. The visible attribution credits SkyChart / Cartes du Ciel, Patrick
Chevalley and contributors. The old bitmap and license-display text in the form
resource were replaced. The paired unit retains its original GPL-2.0-or-later
notice. The new form carries explicit attribution and license metadata in
`skychart/pu_splash.lfm.license`.

The [prior repository naming record](project-name-history.md) and
[offline documentation review](reviewed-offline-docs.md) record the earlier
changes to `pu_main.pas`.
