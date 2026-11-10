<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Free default star catalog terms and adaptation

Credit: ESA/Gaia/DPAC. Gaia mission data are processed by the Gaia Data
Processing and Analysis Consortium, funded by national institutions participating
in the Gaia Multilateral Agreement. Original source/query and exact input pins
are in data/stars/default-inputs.json. Release documentation and credit:
https://www.cosmos.esa.int/web/gaia/data-release-3
https://gea.esac.esa.int/archive/documentation/GDR3/Miscellaneous/sec_credit_and_citation_instructions/
https://www.cosmos.esa.int/web/gaia/credit

The original62723-row Gaia DR3 input retains the ESA/Gaia data-use notice in
LICENSES/LicenseRef-ESA-Gaia-Data-Use.txt. The new compact binary adaptation
(select G<=8, sort, quantize to the documented Catgen format, retain epoch2016,
G/BP/RP and unknown-observation flags) is offered under CC-BY-SA-3.0-IGO.
Full license: LICENSES/CC-BY-SA-3.0-IGO.txt.
https://creativecommons.org/licenses/by-sa/3.0/igo/
No endorsement by ESA, Gaia or DPAC is implied.

Exactly70 bright-star factual records absent from the selected Gaia input are
selected from the pre-Hipparcos Bright Star Catalogue,5th Revised Edition,
Hoffleit and Warren(1991), Yale University Observatory, through HEASARC BSC5P.
https://heasarc.gsfc.nasa.gov/W3Browse/all/bsc5p.html
The facts retain epoch2000 and measured V, with no invented parallax or Gaia
photometry. The owner authorized this limited factual-data fallback after the
US-government alternatives did not establish a complete suitable source.
NASA hosting is not represented as a public-domain grant. The exact selected
facts SHA is f8321a8e955541fec821551334f5c34932c72c0643520a26ca93434deec9f92c.
The complete research BSC table, typesetting, prose and original arrangement are
excluded. Scope and attribution: LICENSES/LicenseRef-BSC5-Limited-Facts.txt.
This is an exact input/output finding, not blanket approval of BSC5 or other data.

Identifier associations export existing HR keys and Gaia source IDs or the
selected BSC HR IDs; they export no additional BSC observations. Own association
format, preparation/verification code, readmes and metadata are GPL-3.0-or-later.
The two original HR constellation connection files stay byte-identical; their
existing separate rights findings remain in data/PROVENANCE.json.

No Hipparcos/Tycho observations enter this default. Original Hipparcos is a
separate optional user download subject to ESA CC-BY-NC3.0IGO, explicit prior
acceptance and private local conversion. Its source and converted payloads
are not distributed in the app, DMG, source archive or release artifacts.
