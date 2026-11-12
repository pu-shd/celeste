# Provisional build release notes — owner review draft

This is a private working build for manual testing. The exact version, fork
commit and automated evidence are recorded in navceleste-handoff-c74.md. Signing,
notarization, final verification and publication have not been performed.
The future product name is NavCeleste; branding, versioning and repository renames
remain deferred until after this handoff. Existing catoastro identifiers are retained.

## Changes

- Native Apple Silicon build in a throwaway macOS VM, with pinned source-built
  FPC/Lazarus, OpenSSL, Xplanet, JPEG and PNG dependencies.
- AppKit HTML display, FCL XML processing, replacement sorting/numeric controls
  and SQLite-only database integration.
- Source-traced WCS polynomial implementation and an independently implemented
  CheckLst script adapter, checked against frozen original observations.
- Reproducible NASA Earth maps, individually sourced planetary textures, Gaia
  DR3 star-density Milky Way contours and DE441 ephemeris-derived data.
- Removal of undocumented optional GRAPPAVar integration, legacy constellation styles with unestablished rights and variable-star sample data. User imports remain
  separate from the retired bundled examples.
- Retained credits, original notices, preferred font source and corresponding
  source inputs; compliance outputs accompany the candidate as documented in
  the handoff. Unresolved redistribution rights remain explicitly identified.

- Startup-phase/exit tracing and a visible provisional revision in the trace.
  A clean-VM check creates a genuine upstream profile and tests the new build
  against it. The owner's original c71 exit remains unconfirmed.

## Testing and known limitations

Automated native launch and structural/data/render gates are recorded per
candidate. Owner manual tests remain required. The pinned Pascal Script runtime
has an existing unsupported native-call bridge on arm64; CheckLst compiler and
direct native binding compatibility checks do not establish successful script
execution. Cocoa also retains its existing Header/ItemEnabled handle behavior.
The default XHIP/Hipparcos catalogue still has unapproved redistribution rights.
The owner queued a free Gaia default and optional in-app Hipparcos download in
[Cartes #117](https://github.com/pu-shd/navceleste/issues/117) after this handoff. Existing source/data findings leave T13.4 unresolved and the publish
gate closed. The handoff identifies the exact candidate and remaining gates;
this draft is not release approval.


The full offline wiki manual is absent from the repository inputs. The upstream
wiki-copy helper emits the same missing-input warnings as c71; release notes,
Varobs help and the available reference HTML are installed. This candidate does
not establish offline wiki availability.
