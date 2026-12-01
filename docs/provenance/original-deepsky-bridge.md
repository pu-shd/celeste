<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Original DeepSky 2000 bridge templates

NavCeleste keeps the four templates for the original Cartes du Ciel DeepSky
2000 bridge. Patrick Chevalley's commits introduce and maintain the bridge
and the templates. His published program grant applies to these original
application files. Each template matches the public program revision
`b2e4038f70bdff0cf994846aea39dff2c05a03bc` byte for byte.
[Published software license](https://www.ap-i.net/skychart/en/documentation/software_license)
[Original bridge source](https://github.com/pchev/skychart/tree/b2e4038f70bdff0cf994846aea39dff2c05a03bc/skychart/sample_client/ds2cdc)

The bridge writes the observer's selected objects to `ds2000.dat` at runtime.
The four bundled assets are chart settings, the CatGen conversion template,
and the CatGen header and format metadata. The third-party application's
object catalog is supplied by its user. It is outside the shipped inventory.
[Original templates](https://github.com/pchev/skychart/tree/b2e4038f70bdff0cf994846aea39dff2c05a03bc/tools/data/sample)
