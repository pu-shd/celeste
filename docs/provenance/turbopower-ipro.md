# TurboPower IPro license research (T1.1)

Recorded 2026-11-08 against Lazarus
`62c14a4d18c81f222127d42ce9b89b922c63fcbf` (the locked Lazarus 4.8 source).

## Decision and practical result

Owner decision O3 already directs catoastro to replace IPro and not rely on an
MPL-2.0 argument. This memo records the research; it does not elect a new license
for IPro or authorize shipping it. T1.2 removes its use from the application.

MPL-1.1's later-version provision permits an upgrade of covered code to a later
MPL. That does **not** by itself supply GPL compatibility. MPL-2.0 section
1.5(b) treats code previously available under MPL-1.1 or earlier, without a
secondary license, as incompatible with secondary licenses. The absence of an
explicit Exhibit B notice in an old file is insufficient to avoid that rule.
This supports the owner's replacement decision; no additional owner decision is
needed to continue T1.2. [MPL-2.0 sections 1.5, 1.12 and 3.3](https://www.mozilla.org/en-US/MPL/2.0/).

## Pinned file review

The [complete inventory](turbopower-ipro-files.json) records all 97 tracked
files under `components/turbopower_ipro/`, with SHA-256, byte count and notice
review fields. The inventory was committed before this memo. Every path and
hash was checked against the prepared locked Lazarus checkout; the path set is
unique and complete. Full-text searches for GNU-family secondary-license
notices and secondary-license exclusion text returned no matches. Individual
license headers were reviewed; no alternative GNU-family grant or special
later-version exclusion was found.

Eleven files carry an explicit MPL-1.1 header: `ipanim.pas`, `ipconst.pas`,
`ipdefct.inc`, `ipdefine.inc`, `ipfilebroker.pas`, `iphtml.pas`,
`iphtmlpv.pas`, `iphttpbroker.pas`, `ipmsg.pas`, `ipstrms.pas` and `iputils.pas`.
Their original notices are preserved in the locked source. Twenty-one other
Pascal/include files have no explicit MPL header; these include split HTML/CSS
implementation units, generated package registration, design units and tests.
The remaining files include build metadata, examples, images and translations.
A missing header is recorded as missing evidence, not interpreted as a grant.
The inventory's flags describe observed text, not a blanket licensing conclusion
for all 97 files. Asset-specific notices also require their own treatment if
those assets are distributed.

## Version upgrade versus secondary-license compatibility

[MPL-1.1 section 6.2](https://www.mozilla.org/en-US/MPL/1.1/) allows recipients
to choose a subsequent published MPL version for covered code. Section 13 and
the optional alternative-license paragraph in Exhibit A are separate mechanisms
for multiple licensing; a later-version election does not invent such an
alternative grant.

Mozilla's [revision FAQ, questions 3 and 6](https://www.mozilla.org/en-US/MPL/2.0/Revision-FAQ/)
explains Mozilla's succession to the license-publishing role and confirms that
recipients may upgrade someone else's MPL-1.1 code. It also instructs recipients
of MPL-only code to add Exhibit B when upgrading to MPL-2.0. Thus the proposed
shortcut from MPL-1.1 to GPL-compatible MPL-2.0 fails on the secondary-license
condition even where the version upgrade itself is available.

This is a documented application of the cited published terms to the pinned
notices, not a claim that the missing-header files acquired additional rights.
No IPro notices or license files have been rewritten, and no third party was
contacted. O7 requests no legal review now.

## Build evidence and remaining work

The baseline c9 candidate uses this exact locked Lazarus source. Its VM build
and automated native test pass, while the separate link-map gate correctly
continues to identify IPro in `cdc.map`. See the Phase 0 progress record and
`work/catoastro-execution/linkmap-c9.json`. This memo does not change that gate.

T1.2 must provide the native HTML view, retain generated detail content, images
and link callbacks, exercise the DSS dialog, and demonstrate no IPro units in
the maps. Its manual detail-window question remains for the owner's candidate
manual test. Final source/notices packaging must still preserve the applicable
licenses of any separately distributed toolchain source.
