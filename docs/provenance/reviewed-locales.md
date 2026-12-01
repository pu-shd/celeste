<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Reviewed application locales

The 1.0 source and installer retain 19 app locales with documented rights.
The original per-file grants cover 17 non-English locales. English comes from
the program's resource-string grant. The French translation names Patrick
Chevalley in its original header. All 287 commits in the imported French PO
history use his `pch@ap-i.net` identity, and the original menu credits him for
French. The [original French PO](https://github.com/pchev/skychart/blob/f72c963b37b0360a92845e3d30826b12b0ac2390/tools/data/language/skychart.fr.po)
is byte-identical to the bundled file. His [published program license](https://www.ap-i.net/skychart/en/documentation/software_license)
grants GPL-2.0-or-later for this application resource. The original credits,
translation bytes and complete GPL terms remain in the source.

The bundled Simplified Chinese widget translation is replaced with the exact
Lazarus 1.0.14 file already verified in [the LCL translation grant](lcl-translations.md).
The `zh_CN` filename is the spelling the app uses. The reviewed `zh-cn` copy
continues to be available under its original grant and linking exception.

An independently written locale menu lists the retained languages. The app's
existing locale resolver falls back to English for settings that request a
retired locale. The retired app translations are Catalan, Czech, German, Greek,
Spanish, Croatian, Hungarian, Icelandic, Italian, Dutch, Norwegian Bokmål,
Norwegian, Polish, Portuguese, Brazilian Portuguese, Russian, Slovenian,
Ukrainian and Traditional Chinese. The old translation workflows and other
unreviewed source-only locale files also leave the distribution source tree.
The exact former paths and digests are preserved in the rights ledger and the
private development history retains the original contributors' notices.
