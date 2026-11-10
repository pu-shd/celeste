Free default-star catalog inputs and generated catalogs

Gaia DR3:62723 sources with G<=8. Positions are ICRS at epoch2016;
magnitudes retain their G/BP/RP bands. Credit: ESA/Gaia/DPAC.
Gaia archive: https://gea.esac.esa.int/archive/
Data-use credit: https://gea.esac.esa.int/archive/documentation/GDR3/Miscellaneous/sec_credit_and_citation_instructions/
The generated Gaia catalog is distributed as a CC BY-SA3.0IGO adaptation;
its license text accompanies the application. The pinned original input retains
the ESA Gaia data-use permission and credit recorded with that source file.

Bright supplement:70 selected factual observations from the pre-Hipparcos
Bright Star Catalogue,5th Revised Edition (1991), D.Hoffleit and W.H.Warren Jr.,
Yale University Observatory; HEASARC BSC5P. These retain epoch2000, Johnson V
and the original measured proper motions. The complete BSC input is not copied
by this pipeline. Scope and interpretation: LicenseRef-BSC5-Limited-Facts.
https://heasarc.gsfc.nasa.gov/W3Browse/all/bsc5p.html
No Hipparcos/Tycho observation is an input to these generated catalogs.

The measured match uses epoch2016 and a30arcsec radius. Existing Gaia stars
HR4800/5880/5958 are excluded from the BSC gap supplement; their DR3 G values
fall beyond this compact default's magnitude selection. Only the remaining70
missing-star facts are included. The identifier-only associations preserve all
820 constellation endpoints and2853 available existing HR/name references;
31 optional named references outside the established selection are listed in
selection.json. Their missing observations are not invented or filled from an
unapproved source. The two original constellation connection files are retained.

Gaia and BSC reference epochs remain distinct. The application uses each
constellation endpoint's own epoch. Unknown proper motion, parallax and BP/RP
are explicitly flagged; negative measured parallaxes remain measured values.
Positions use integer milliarcseconds, magnitudes millimagnitudes, and precise
motion/parallax float fields. Gaia IDs retain all19 decimal digits in both
records and search keys, using Catgen's existing text-ID format.

The catalog files are regenerated inside the isolated build environment from
pinned source inputs; no generated binaries need to be committed. The pipeline
checks every decoded native observation and every output checksum. Full
provenance, input manifests and pipeline sources accompany the application.
