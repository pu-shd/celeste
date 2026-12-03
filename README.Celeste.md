<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Use Celeste

Celeste is an independent fork of SkyChart / Cartes du Ciel by Patrick Chevalley
and contributors. It keeps the sky charts, observing tools, and INDI support
and ships as a single Apple Silicon download.

## Celeste and SkyChart

Celeste's advantage is its Mac package and the records for its bundled data.
The `1.0.0-rc.9` DMG uses Developer ID signing and Apple notarization. The app
passed Gatekeeper and launched on a clean macOS VM. The package includes its
planet renderer and networking libraries.
[Release procedure](https://github.com/pu-shd/celeste/blob/packaging/docs/release.md)

Celeste includes a curated Gaia DR3 bright-star catalog, OpenNGC objects and
reviewed textures. The source and data review records their origins, licenses,
and preparation steps. The release includes the corresponding source and
license notices.
[Star catalog record](docs/provenance/default-star-inputs.md) ·
[Source and data review](docs/provenance/rights-review-ledger.md)

SkyChart also offers Apple Silicon beta builds. Use the upstream downloads for
Intel Macs, Windows, or Linux. Check SkyChart's catalog options if your workflow
depends on a specific older or add-on catalog.
[SkyChart downloads](https://www.ap-i.net/skychart/en/download) ·
[SkyChart beta builds](https://sourceforge.net/projects/skychart/files/0-beta/)

## Install and try Celeste

1. Open the Celeste DMG supplied by the release maintainer.
2. Drag the whole **Celeste** folder to **Applications**. The app uses the
   libraries and data in that folder.
3. Open **Applications → Celeste → Celeste.app**.
4. If Celeste offers to import a SkyChart profile, close SkyChart before
   accepting the copy. Decline to start with a fresh profile.

On macOS, Celeste uses `~/Library/Application Support/Celeste` for its profile.
SkyChart uses `~/Library/Application Support/skychart`. Each app saves changes
to its own profile. Imported paths to external catalogs still point to the
same files.

Celeste uses Light appearance by default on macOS. To match your Mac's Light,
Dark, or Auto setting, open **Celeste → Settings** and enable **Follow macOS
appearance**. Celeste saves the choice and applies it immediately.

Enable chart automation in system settings and restart Celeste. If you run the
TCP server in both apps, give each server a different port.
[Chart automation settings](docs/provenance/startup-behavior.md) ·
[Project naming and profile history](docs/provenance/project-name-history.md)

[Report an issue or request source](https://github.com/pu-shd/celeste/issues) ·
[Build instructions](https://github.com/pu-shd/celeste/blob/packaging/docs/build.md)
