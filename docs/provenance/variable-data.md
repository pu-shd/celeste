<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Variable-star and asteroid sample retirement (T10.6)

The frozen inventory in tests/data/retired-variable-data.json records the size
and SHA256 of all96removed source assets before removal;95were installer inputs.
It covers88GCVS constellation tables, their readme and united.txt chart index,
AAVSO easy-plan/data samples, VSX type descriptions, and both LCDB tables.
No redistribution permission for these particular archived versions was found
in the repository. Their existing NOASSERTION records and matching REUSE
exceptions are removed, never relabeled or rehashed. The historical installer
vector remains unchanged; its comparison subtracts only this explicit retirement.

The GCVS readme identified16,000stars and warned that the ephemerides were old:
https://www.sai.msu.su/gcvs/gcvs/ and https://cdsarc.cds.unistra.fr/viz-bin/cat/II/250.
AAVSO describes personal/research/publication use and acknowledgements at
https://aavso.org/search-and-download-data/ and
https://archive.aavso.org/sites/default/files/2025-10/Data_Usage_25-10-01.pdf.
That guidance is not treated as a grant to redistribute these extracted samples.
Users can request current VSX information at https://vsx.aavso.org/ and
observational data at https://aavso.org/search-and-download-data/ under their terms.
LCDB documentation: https://www.minorplanet.info/docs/lcdb_readme.pdf.
No third party was contacted and no permission or public-domain status is claimed.

VarObs starts with an empty selection if its saved/default private plan is absent;
existing user files remain untouched. File/Open retains explicit local import.
Its optional CD chart index now comes from the user's selected chart directory,
with a useful missing-file message rather than an unhandled file-open exception.
SkyChart's existing missing VSX descriptions yield empty arrays; LCDB readers
already reject missing files. Its asteroid-update menu explicitly invokes remote
LCDB updates on user request; no new startup network request is introduced.
Current provider terms remain the user's responsibility for personally acquired data.

The installed-data gate checks complete absence of all95retired paths. Fork CI,
VM launch/native automated tests, source/map gates and packaging CI are required
before acceptance. Owner manual tests remain separate.
