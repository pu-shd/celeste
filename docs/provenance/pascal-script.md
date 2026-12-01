<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Retained RemObjects Pascal Script

Under owner O5, scripting is retained. The pinned Lazarus source contains
components/PascalScript/LICENSE.md, copyright Carlo Kok and RemObjects Software,
2000–2014. Clause3 requires a visible About/documentation credit and source URL.
The About page creates both labels before DPI scaling, keeps them on its default
tab, and provides a website link. NOTICES.txt repeats the required credit.
The original source license is unchanged and is included in the Lazarus archive.

A dedicated isolated native harness opens the actual About form, verifies visible
labels, bounds, link binding and persistence after language refresh, and closes it.
It never clicks the external link. Physical visual review remains owner-only.
Runtime/CI evidence must be linked in issue [Cartes #28](https://github.com/pu-shd/celeste-archive/issues/88) and the packaging progress log
before task acceptance. The later catoastro About design remains a review draft.
