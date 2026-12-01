# Draft message to Patrick Chevalley

**Owner review draft. Not sent. No third party has been contacted.**

Hello Patrick,

I am preparing a private Apple Silicon build of a fork of SkyChart / Cartes du
Ciel. The owner cleared the product name Celeste. Product identity is centralized
in one branding unit, and product-name translation overlays preserve the
original translation files. Your history, authorship and original notices are retained.

The changes include source-built native dependencies in an isolated macOS VM,
AppKit HTML and FCL XML replacements, replacement sorting and numeric controls,
a SQLite-only configuration, GPL-compatible WCS polynomial sources, and
independently generated DE441 and Gaia visualization data. The default star
catalog is regenerated from Gaia DR3 with a small attributed selection of
pre-Hipparcos bright-star facts. The optional original ESA star catalog requires
prior acceptance of its terms, then downloads from the original source and
converts privately; no converted non-commercial catalog is distributed. Optional material
with unestablished redistribution scope has been removed or replaced. Lazarus,
FPC, Synapse, Pascal Script and other retained components keep their credits
and applicable license obligations.

We have recorded component origins, original behavioral vectors, replacement
provenance, license interpretations and corresponding-source inputs. The
program-wide GPL2-or-later grant on your software-license page is distinguished
from third-party component and data terms. We are preparing the combined work
for GPL3-or-later distribution while preserving original per-file grants.
Remaining rights questions are documented separately; a successful provisional
build is not being represented as permission to redistribute every input.

Before any public announcement, I would like you to have a chance to review the
technical changes and attribution. We would like to offer the original fixes
for BGRABitmap gradient direction qualification (`4d606118`) and bundled library
loading from Appdir (`2774e567`), plus other fixes you find useful.

For historical provenance, can you clarify the original terms for plan404 and
getdss, the IPro sources, the truncated “or later” notices, and the sources of
the original Milky Way contours, planetary textures and constellation figures?
We have replaced or removed affected material where necessary; these questions
are specific to documenting the original sources and do not presume a grant for
third-party work. The owner will decide whether to send this revised message.

Thank you for making SkyChart available and preserving its long development
history.

[Owner name / preferred contact, to be completed before sending]

## Review notes

- W15 upstream tracking is issue-only; see [the merge procedure](../upstream-merge.md).
  Upstream 4.3-5056 is already incorporated, including its Sesame and Celestrak
  fixes. Do not offer those upstream-authored changes back as Celeste work.
- Candidates to offer remain the original BGRABitmap qualification fix
  (`4d606118`) and bundle-relative library loading (`2774e567`). Also assess the
  original explicit-profile-import early-exit diagnostics and native URL test
  vectors for general usefulness. Extract a small patch and check provenance
  before adding any candidate to the owner's outgoing draft.
- Clean-room replacements must not be described as ports of upstream changes.
  Keep product-specific identity/catalog policy separate from general bug fixes.

- No sending action is authorized by this file.
- Use the final build/source references in celeste-handoff.md before sending.
- Keep licensing questions specific; do not imply that a project-wide grant
  licenses third-party data or code.

## [Cartes #49](https://github.com/pu-shd/celeste-archive/issues/109) evidence pass: additional draft candidates

Source [PR59](https://github.com/pu-shd/celeste-archive/pull/59) records verified
SPDX sidecars for existing explicit tool grants and component metadata fixes.
Assess small metadata-only patches against the original grants before offering
them. The scoped LCL, X.org and WebM evidence is available for provenance
questions; it does not grant adjacent third-party assets. The libsql GPL election
is a recorded downstream choice under existing terms, not a new upstream grant.
No request or patch has been sent. The owner chooses and sends any proposal.
