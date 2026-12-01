<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Observer-supplied variable-star aliases

Search by the variable's catalog designation in the app. For a personal alias,
place `varcross.txt` in the app's private data directory and restart. Each
line contains `GCVS `, the destination catalog designation, an equals sign,
and the alias to search for. The [example file](../../tools/data/alias/example.txt)
shows the format. The app ignores blank lines, comments and incomplete rows.

The installed program continues to accept the older application-directory
path when no private file is present. The legacy compiled cross-identification
table leaves the installer and corresponding source. Users can supply a local
table or search by the standard name catalog included in the installation.
