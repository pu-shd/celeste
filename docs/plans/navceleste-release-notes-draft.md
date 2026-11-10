# NavCeleste 1.0.0-rc.5 — draft for owner review

NavCeleste is a modified version of SkyChart; not endorsed by its authors.
Based on SkyChart / Cartes du Ciel, copyright Patrick Chevalley and contributors.
The combined application is GPL-3.0-or-later; individual component and data
licenses and credits remain separate. Upstream source version: 4.3-5056.
Support and source requests:
https://github.com/pu-shd/navceleste/issues

The provisional build uses fork main 2f7d16f217d653b24bca39c63bf5a2dac0e1a94b
and packaging snapshot dd1a02d6a816b937a5d075d84d2eeb3408fa3d53.
The complete VM build, all seven automated native checks and independent artifact/source proof pass. Exact evidence is in navceleste-handoff.md.
The owner has not approved manual tests, icon drafts, About text, release notes
or the DMG README. Signing/notarization/verification/publishing have not run.

- Centralized product identity, bundle IDs, source/support URLs, network identity
  and versioning; 43 separate product-name translation overlays preserve upstream
  PO files and authorship. Upstream 4.3-5056 merged and passed a full VM/native
  build before rebranding. The reviewed rebrand footprint remains 17 upstream files.
- Private NavCeleste data directory with explicit accept/decline import of an
  existing SkyChart profile. Original upstream files remain unchanged. Required
  clean-VM checks exercise a real upstream-created database without an INI.
- Regenerated Gaia DR3 default through G8 (62723 stars) plus exactly 70 selected
  pre-Hipparcos BSC bright-star factual observations. Recorded inputs, selected
  facts, attribution and 107-file generation recipe accompany the source.
  Default app/DMG/source assets contain no Hipparcos/Tycho observational payload.
- Optional extended original Hipparcos catalog: prior explicit terms acceptance,
  original-source download, pinned hashes, private bundled-converter processing,
  local source/date/checksum/NOTICES records and conditional About credit.
  The optional primary replaces Gaia in the view to avoid duplicate stars;
  free HR fallback preserves constellation references. No converted NC catalog
  is hosted or distributed. Actual consent, all 117955 records, settings Apply,
  About credit and optional-only rendering have native regression evidence.
- Native Apple Silicon VM build, source-built toolchain/OpenSSL/Xplanet/image
  libraries; retained GPL notices, data provenance, corresponding source and
  SPDX2.3 inventory. This work does not approve unresolved data/source rights.

Known limits: the provisional release gate remains closed on other source/data
rights findings. Manual retest of the owner's original c71 exit is still needed;
that symptom has not been reproduced by the mandatory VM profile probe. The
retained Pascal Script runtime's unsupported arm64 native-call bridge and Cocoa
Header/ItemEnabled behavior remain documented; direct adapter/compiler vectors
do not establish full script execution. Full offline wiki content is absent
from source inputs; available reference HTML and companion help are included.

Original editable full-bleed main/VarObs/CatGen icon drafts remain review assets,
with final export/installation awaiting the owner. This draft is not public
release approval and does not authorize sending the upstream message.
