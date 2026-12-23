<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->

# Product versions (T12.7)

`skychart/cu_branding.pas` is the sole product-identity definition. ProductVersion
uses1.0.0-rc.N, initially1.0.0-rc.1; ProductShortVersion is1.0.0 and the Apple
bundle build version is1.0.0fcN. Candidate counters are1..255. A new candidate
updates these canonical constants in a reviewed commit. ProductUpstreamVersion
independently records4.3-5056. The packaging repository validates the requested
version against all four constants before building, and names every product
artifact from ProductSlug. Bundle names, IDs, URLs and data directory remain
in this same unit.

The upstream cdc_version.inc and its inclusion remain unchanged: cdcver4.3u (4.3t before the 4.3-5070 merge)
is the settings/catalog compatibility version, not the product's marketing
version. Replacing it with1.0.0 would incorrectly classify existing upstream
settings as newer than the application. The main caption, About label and
startup trace reference ProductBuildLabel; download callers pass ProductVersion
to the existing canonical user-agent function. Credits, author attribution,
original PO files, translations and T12.6 notices/CHANGES.md are unchanged.

The existing static network check is updated to require the canonical product
version argument, while its native tests retain coverage of generic/custom
agent handling. Six additional native version vectors run through the required
About/identity script in ARM64 Linux containers and macOS VMs. The footprint
remains17 explicitly allowed upstream files; no new upstream file is added
for product versioning. The original upstream version include stays byte-for-byte.

Apple specifies three numeric components for the visible short version and
supportsfcN final-candidate suffixes in development build versions:
https://developer.apple.com/help/glossary/version-number/
https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/CoreFoundationKeys.html

These are provisional candidates for owner review and manual testing. Version
metadata does not authorize signing, notarization, verification or publishing.
