<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Historical Lazarus LCL translation grants

Twenty-one installed translation files are byte-identical to files in official
Lazarus 1.0.14, commit `403d22e9e87bc374fb528672413608caead72759` (peeled tag
`lazarus_1_0_14`). `data/lcl-translation-grants.json` records each installed path,
original source URL, upstream filename and exact SHA256. The proof includes
three byte-identical renamed copies: `lclstrconsts.en.po` comes from
`lclstrconsts.po`, `lclstrconsts.pt.po` from `lclstrconsts.pt_BR.po`, and
`lclstrconsts.zh-cn.po` from `lclstrconsts.zh_CN.po`.

That release's original `COPYING.txt` explicitly assigns the `lcl` directory to
the modified LGPL. Its `COPYING.modifiedLGPL.txt` and `COPYING.LGPL.txt` contain
the linking exception and the GNU Library General Public License version 2,
June 1991. Their complete original text and the directory license map are
retained in `LICENSES/LicenseRef-Lazarus-LCL-1.0.14.txt`. This version-specific
identifier records those actual terms without guessing a different LGPL
version or a broader grant on other translations. Original translator headers
and all translation bytes remain unchanged. The complete translation source
and original license terms remain in corresponding source.

Primary immutable evidence:

- https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/403d22e9e87bc374fb528672413608caead72759/COPYING.txt
- https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/403d22e9e87bc374fb528672413608caead72759/COPYING.modifiedLGPL.txt
- https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/403d22e9e87bc374fb528672413608caead72759/COPYING.LGPL.txt

The dataset checker accepts this grant only for the frozen 21 records with
their exact installed/source paths, bytes, origin and evidence. It does not
extend the compiled-code or general data license allowlists. The manifest and
supporting evidence have independently pinned hashes; changed or missing
evidence fails. Tests also reject reuse of this grant on another path, source,
hash or license. The other eight installed LCL files remain pending; a common
filename, translator name or project association is insufficient to approve
them. SkyChart's other pending translations are also unchanged.

Original retrievals and comparisons are retained outside Git under
`work/catoastro-execution/T13.4-49/lcl-retrievals/` and `lcl-grant/`. Those
retrievals were inspected only as data; nothing downloaded was executed.
