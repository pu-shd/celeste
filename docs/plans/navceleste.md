# Plan: NavCeleste, a license-clean macOS astronomy app derived from SkyChart

Current [Cartes #49](https://github.com/pu-shd/navceleste/issues/109) evidence pass: [rights-review handoff](rights-review-handoff.md).
REUSE exceptions: 469; ScanCode exceptions: 20; pending installed-data records:
109. Both clearance reviews remain open; all 1181 data identities are unchanged.

Current repository layout (owner decision, 2026-11-11): private
`pu-shd/navceleste` holds source on `main` and packaging on `packaging`.
The [consolidation handoff](repository-consolidation-handoff.md) records preserved
histories, accepted CI/VM/native evidence, credential retirement and remaining
release blockers. Historical repository names and evidence below are retained.

Status: proposed (2026-11-08). Owner: repository owner. Executors: one long-running agent
or a pool of agents, coordinated as described in [Operating rules](#operating-rules-for-agents).

This plan turns the independent macOS packaging of SkyChart / Cartes du Ciel into a
separately named application, **NavCeleste** (working name during Phases 0–1: catoastro), that can be published without the license
blockers found in [docs/licenses.md](../licenses.md). Every blocker is resolved by
rewriting, substituting, removing, or documenting, never by ignoring it. NavCeleste remains
free software: the whole is distributed under **GPL-3.0-or-later**, upstream copyright and
attribution are kept, and it is clearly identified as a modified version of SkyChart by
Patrick Chevalley, not endorsed by him.

**Naming (owner decision, 2026-11-09).** The product name is **NavCeleste**. Until T12.8,
the working name `catoastro` stays in existing identifiers: the fork repository
`pu-shd/catoastro`, the packaging branch `catoastro`, the milestone, labels, the
`CATOASTRO_SOURCE_SSH_KEY` secret, file paths such as `docs/plans/catoastro-*.md`, and code
identifiers. Hashed or signed evidence (provenance attestations, recorded vectors, release
records) keeps the name it was produced under and is never rewritten.

## Active owner instructions (2026-11-09 follow-up)

The W12 deferral is lifted and NavCeleste name clearance is cleared. Merge
upstream4.3-5056 and pass a full VM build/native run before rebranding. Rename only
the fork repository; cartes keeps its name. Branch/milestone renames happen last
within T12.8. Versions then use4.3-5056-cN provisional until T12.7.

Keep the branding diff small: one branding unit owns product name, bundle IDs,
URLs, user agent, data-directory identity and About text. Other units reference
it. Deliver product-name translations as separate overlays or a build-time
substitution, preserving upstream PO files where possible and all attribution.
The T12.6 notices and CHANGES.md remain unchanged during rebranding, superseding
the earlier instruction to rename their contributor wording. Preserve hashed
historical evidence. A test/report enumerates every upstream file changed by
branding against upstream/4.3-5056, with an explicit allowlist and a prebrand-fork
comparison so earlier fork changes do not mask footprint growth.

Icons, release notes and DMG README remain drafts for owner review. T10.8 uses
measured Gaia bright-star gaps and fills only those, preferring US-government
public-domain data; otherwise use BSC5 factual rows with recorded attribution.
Hipparcos/Tycho-derived data never ship by default. The final report for this run
is docs/plans/navceleste-handoff.md. All prior release-stage hard limits apply.

## Contents

1. [Goal and definition of done](#goal-and-definition-of-done)
2. [Starting point](#starting-point)
3. [Architecture decisions](#architecture-decisions)
4. [Operating rules for agents](#operating-rules-for-agents)
5. [Workstreams and tasks](#workstreams-and-tasks)
6. [Schedule and dependencies](#schedule-and-dependencies)
7. [Owner decisions and actions](#owner-decisions-and-actions)
8. [Risks](#risks)
9. [Appendix: inventory of encumbered code](#appendix-inventory-of-encumbered-code)

## Goal and definition of done

NavCeleste 1.0 for Apple Silicon is ready to publish when **all** of these hold:

1. No linked code carries a license that is unknown, absent, or incompatible with
   GPL-3.0-or-later. Proof: the FPC link map of every shipped executable and dylib (`-Xm`)
   contains none of the forbidden units in [the appendix](#appendix-inventory-of-encumbered-code),
   and a ScanCode report over the source tree shows no unknown/incompatible license in
   compiled directories.
2. Every shipped data file appears in a provenance manifest with origin URL, license,
   checksum, and the script that produced it; none has undocumented rights.
3. The DMG contains `LICENSES/` (GPL-3.0, GPL-2.0, LGPL-3.0, LGPL-2.1, MPL-2.0, Apache-2.0,
   BSD-3-Clause, CeCILL-2.1, CC-BY-SA-4.0, CC-BY-4.0, MIT, as applicable) and a generated
   `NOTICES.txt` with every required credit (Synapse, CALCEPH, HEALPix, WCSTools, OpenSSL,
   IJG, libpng, OpenNGC, Gaia/CDS, JPL, IERS, MPC, Espenak, and any kept component's credit).
4. The source tarball published beside the DMG contains the exact source of everything
   shipped (NavCeleste fork commit, Lazarus, FPC, OpenSSL, xplanet, libjpeg, libpng, data
   pipelines and their inputs or download manifests).
5. Branding: no “Cartes du Ciel” or “SkyChart” product naming, bundle IDs, icons, or
   private-directory names remain, except in attribution and in the import of existing
   SkyChart settings.
6. In `upstream.lock.json` (renamed as appropriate) every `license_review` item is
   `approved` and no `corresponding_source` is `UNRESOLVED`, so the existing publish gate
   passes.
7. The full release pipeline passes: VM build, candidate test, Developer ID signing,
   notarization, final test in the clean VM (manual questions answered by the owner),
   `publish --dry-run`.

## Starting point

Read these first; they are the ground truth.

| What | Where |
| --- | --- |
| Packaging, signing, notarization, VM build and test tooling | this repository (`pu-shd/cartes`); `README.md`, `AGENTS.md`, `docs/build.md`, `docs/release.md` |
| License findings this plan resolves | `docs/licenses.md` |
| Upstream pin | `upstream.lock.json`: `pchev/skychart` tag `4.3-5054`, commit `b2e4038f70bdff0cf994846aea39dff2c05a03bc` |
| Patches already carried | `patches/0001-bgrabitmap-qualify-gradient-direction.patch`, `patches/0002-macos-load-bundle-libraries-from-appdir.patch` |
| Toolchain | `toolchain.lock.json`: FPC 3.2.3 (`fixes_3_2` at `12e49a77…`), Lazarus 4.8, CLT 27.2, macOS 27.2 build VM (Tart) |
| Verified state | provisional build `4.3-5054-c1` passed build, candidate test, signing, notarization, and the final clean-VM test on 2026-11-08 |

Build and test commands (packaging repo, macOS host with the VM backend):

```zsh
./scripts/test.sh --local                                   # lint, types, 200+ tests
./scripts/fetch.sh  --version V --provisional               # pinned sources + patches
./scripts/build.sh  --version V                             # compile in a throwaway VM
./scripts/test.sh   --native --version V --automated-only   # launch checks in a VM window
```

## Architecture decisions

**AD1. Source of truth moves to a fork.** Rewrites are too large for a patch queue. Create
`pu-shd/catoastro` (owner action; renamed to `pu-shd/navceleste` in T12.8) from `pchev/skychart` with full history, branch `main`
from tag `4.3-5054`, and apply patches 0001 and 0002 as its first commits. The packaging
repository pins the fork commit instead of upstream and records upstream as `based_on`.
Upstream changes are merged into the fork deliberately (`upstream/*` tags), never
automatically.

**AD2. License of the whole: GPL-3.0-or-later.** Forced by `skychart/u_290.pas` and
permitted by every “or later” grant. New code is GPL-3.0-or-later with SPDX headers.

**AD3. Remove before rewrite.** For each encumbered piece choose the cheapest option that
fully resolves it, in this order: (a) a documented license path that already exists, (b) a
compatible substitute already in the toolchain (FPC/Lazarus packages), (c) removal of a
niche feature, (d) a clean-room rewrite, (e) asking the rights holder (in parallel, never
blocking). If a rights holder grants permission later, the rewrite may be kept anyway.

**AD4. Clean-room for anything rewritten from encumbered code.** See the protocol below.
Code with no license grant may be read, but its expression may not be copied.

**AD5. macOS first.** NavCeleste ships for macOS on Apple Silicon. A replacement may use
Cocoa APIs directly through FPC's `CocoaAll` bindings. Cross-platform fallbacks are a
non-goal unless cheap; never break compilation of the LCL code paths that remain.

**AD6. Data is code.** Every shipped dataset is produced by a script in the fork
(`tools/data-pipeline/…`) from pinned inputs (URL plus checksum), and listed in
`data/PROVENANCE.json`. CI rejects shipped files that are not in the manifest.

**AD7. Verification is mechanical.** Forbidden units are checked in link maps; licenses by
REUSE lint and ScanCode in CI; behavior by tests written before the change (test vectors
recorded from the current build where outputs must stay identical).

## Operating rules for agents

### General

1. Read `AGENTS.md` in both repositories. Apple Silicon only. No secrets, certificates,
   `.env*`, build output, `CLAUDE.md` or `.claude/` in commits.
2. One task per branch: `ws/<task-id>-<slug>` (for example `ws/T2.1-fcl-xml`). Pull requests
   go to the fork's `main` (code, data) or the packaging repo's `navceleste` (tooling). Small,
   focused commits; refactors and behavior changes in separate commits; no agent
   attribution in commit messages.
3. Tests first. For a replacement, first add tests (or recorded test vectors) that pass on
   the current code, then replace, then show they still pass.
4. Every PR must pass: fork CI (REUSE lint, license scan, compile check), packaging CI, a VM
   build (`build.sh`) and `test.sh --native --automated-only`. Attach the automated report
   and, for removals, the link-map excerpt proving the unit is gone.
5. Never weaken a gate to get green. If a gate is wrong, fix the gate in its own PR with a
   test.
6. Record every replaced or removed component in `docs/provenance/<component>.md`: what
   was there, its license problem, what replaced it, who wrote the spec and who
   implemented it, inputs used, and the verification evidence.
7. Stop and ask the owner on anything marked **OWNER**, on any license interpretation not
   already settled in this plan, and before deleting user-visible features beyond those
   listed here.

### Clean-room protocol

For every upstream merge, changes to clean-room-replaced code (`mrecsort` →
`recordsort`, `enhedits` → `catoedits`, CheckLst / `upsi_checklst`) are never
ported by reading upstream's code. If the behavior change matters, a new spec,
review and implementation run in separate processes with no shared source
context, as in T5/T6/T8.4. See [the upstream merge procedure](../upstream-merge.md).

Applies to tasks marked **clean-room** (T5, T6, T9, optional T3.2 and T8.2).

* **Spec author** (one agent): may read the encumbered source and its callers. Writes
  `docs/specs/<component>.md` containing only behavior: public API surface (names,
  signatures, published properties and events as used by NavCeleste), file formats,
  invariants, error cases, and test vectors (inputs and expected outputs captured by
  running the current build). No source code, no pseudo-code transcribed from the
  original, no comments copied.
* **Reviewer** (a different agent): checks the spec for copied expression before release
  to implementers.
* **Implementer** (a different agent, fresh context): works in a worktree where the
  encumbered directory has been deleted. Uses only the spec, public documentation, and
  standard references. Signs off in `docs/provenance/<component>.md` that the encumbered
  source was not consulted.
* The orchestrator enforces separation by giving implementers a worktree without the
  encumbered paths and by not passing the original source in prompts.

### Agent roles for a pool

| Role | Count | Responsibilities |
| --- | --- | --- |
| Orchestrator | 1 | Owns this plan, assigns tasks, enforces dependencies, clean-room separation, and gates; merges PRs; reports to the owner |
| Spec authors | 1–2 | Clean-room specs and test vectors |
| Implementers | 3–6 | Code workstreams, one task each at a time |
| Data engineer | 1 | Data pipelines and provenance manifest (W10) |
| Verifier | 1 | Builds in the VM, runs native automated tests, link-map and license checks, reviews PRs against acceptance criteria |

A single long-running agent can play all roles sequentially, but must still keep spec
authoring and implementation for a component in separate sessions with no shared context.

## Workstreams and tasks

Task IDs are referenced in branches, PRs, and provenance records. “Accept” lists the
acceptance criteria; all tasks also inherit the general PR requirements.

### W0. Foundation (blocks everything)

| Task | Description | Accept |
| --- | --- | --- |
| T0.1 **OWNER** | Create `pu-shd/catoastro`; decide bundle-ID prefix, website/support URL, contact address for source requests; run a trademark and name search for “catoastro” (a web search on 2026-11-08 found no existing app of that name, which is not a clearance) | Recorded in `docs/plans/navceleste-decisions.md` |
| T0.2 | Import `pchev/skychart` history into the fork, tag `upstream/4.3-5054`, apply patches 0001–0002 as commits | Fork `main` builds in the VM identically to the packaging repo's last build (same file manifest) |
| T0.3 | Packaging repo: pin the fork (url, ref, commit) instead of upstream; record `based_on: pchev/skychart@b2e4038f`; empty `patches/`; update tests | `verify-inputs`, CI, and a VM build pass |
| T0.4 | Link-map gate: build with FPC `-Xm`, collect `.map` files from the VM, and add a structural check that fails on any unit listed in the appendix's forbidden table | Gate fails on the current code (lists IPro, xmlparser, mrecsort, enhedits, getdss, plan404 units) and passes once those tasks land |
| T0.5 | Adopt REUSE in the fork: `LICENSES/`, SPDX headers for headerless project files (GPL-2.0-or-later per `skychart/gpl.txt`, unless stated otherwise), `.reuse/dep5` for data; `reuse lint` in fork CI | `reuse lint` passes on everything except the encumbered paths, which are listed as known exceptions until removed |
| T0.6 | ScanCode Toolkit report in fork CI over compiled directories, with an allowlist of licenses compatible with GPL-3.0-or-later | CI artifact; job fails on new unknown or incompatible detections |
| T0.7 | Fork CI compile check on Linux (FPC/Lazarus in a pinned Docker image, LCL `nogui` or `gtk2`) to catch compile errors without the macOS VM | Job compiles `cdc`, `varobs`, `catgen` |

### W1. TurboPower IPro (MPL-1.1 only)

Used by `skychart/pu_detail.pas` (object details) and `skychart/pu_getdss.pas`.

| Task | Description | Accept |
| --- | --- | --- |
| T1.1 | Research memo: can recipients use the Lazarus IPro files under MPL-2.0 via MPL-1.1 §6.2 (MPL-2.0 is GPL-compatible unless marked “Incompatible With Secondary Licenses”)? Check every IPro file's notice for exclusions | `docs/provenance/turbopower-ipro.md` memo; **OWNER** decides whether to rely on it |
| T1.2 | Regardless of T1.1, replace IPro in NavCeleste with `cu_htmlview.pas`: a Cocoa view (`WKWebView`, or `NSTextView` with HTML import into `NSAttributedString`) hosted in an LCL control, with link-click callbacks and the same HTML that `pu_detail` already generates | Link map has no `Ip*` units; detail window shows object data, images and working links (native test manual question added); `pu_getdss` dialog works |

### W2. destructor.de XML parser (no-fee clause)

Used by `component/vo/cu_vo.pas`, `cu_vodata.pas`, `cu_vocatalog.pas`, `cu_vodetail.pas`,
and `component/vosamp/cu_sampclient.pas`.

| Task | Description | Accept |
| --- | --- | --- |
| T2.1 | Record test vectors first: saved VOTable responses (VizieR, a TAP service) and SAMP messages; tests asserting parsed results from the current code | Tests pass on current code |
| T2.2 | Port the VO and SAMP code to FPC `fcl-xml` (`DOM`, `XMLRead`, or `SAX`), static-linking exception. Delete `component/xmlparser` | Same tests pass; link map has no `LibXmlParser`/`LibXmlComps`; VO catalog download works in the VM |

### W3. getdss (no license grant)

`libgetdss.dylib` decompresses DSS/RealSky CD-ROM plates; used by `fu_chart.pas`,
`pu_getdss.pas`, `pu_main.pas`.

| Task | Description | Accept |
| --- | --- | --- |
| T3.1 | Remove CD-ROM extraction: stop building and installing `libgetdss`, remove `cat/RealSky` plate lists and the CD-ROM options in `pu_getdss`; keep online DSS/sky-survey image download (HTTP); update packaging `REQUIRED_PATHS` | No `libgetdss.dylib` in the app; online DSS download works; no dangling menu items |
| T3.2 (optional, **clean-room**) | Reimplement H-transform decompression from the published algorithm (R. L. White, “High-performance compression of astronomical images”, 1992) and STScI's public format documentation, only if the owner wants CD-ROM support back | Decodes recorded sample plates bit-identically |

### W4. plan404 (no license)

Moshier's DE404 fit; used by `cu_planet.pas`, `pu_main.pas`, `pu_tray.pas`,
`u_constant.pas`. CALCEPH (CeCILL-2.1, kept) already reads JPL ephemerides; the build ships
DE440 for 2000–2050 only (`data/jpleph/lnxp2000p2050.440`).

| Task | Description | Accept |
| --- | --- | --- |
| T4.1 | Make CALCEPH plus JPL ephemerides (US-government work, public) the primary source over a wider default span (for example DE440 1550–2650 trimmed to the bodies used), with an optional in-app download of DE441 for ancient and far-future dates | Positions match JPL Horizons within 0.1″ across the span (tests with recorded Horizons vectors) |
| T4.2 | Replace plan404 as the out-of-range fallback with NavCeleste's own compact model: an offline fitter (Python, in `tools/data-pipeline/planfit/`) that fits periodic or Chebyshev series to DE441 over −3000…+3000, emits coefficient tables, and a small evaluator in Pascal. Written from first principles and JPL data only; not derived from plan404 | Deviation vs DE441 within 1″ (inner planets) and 2″ (outer) over the fitted range, documented in the provenance record; `pu_tray` uses the new API |
| T4.3 | Delete `library/plan404` and its loader code | Link map and app folder have no plan404 |

### W5. mrecsort (no grant) **clean-room**

Fixed-record sort used by the catalog generator (`catgen`, `pu_catgen`) through the
`mrecsort` package unit.

| Task | Description | Accept |
| --- | --- | --- |
| T5.1 | Spec and test vectors: catalog-generator inputs and the exact output files produced by the current build | Spec reviewed |
| T5.2 | Implement an external merge sort over fixed-size records with the API the callers use | `catgen` outputs byte-identical to the recorded vectors; link map has no `mwFixedRecSort`/`mwCompFrom` |

### W6. enhedits, Paul Warren part (no grant) **clean-room**

`TLongEdit` (66 form instances), `TFloatEdit` (83) and `TMouseUpDown` (40) in `.lfm` files;
`TRightEdit` is public domain and may be kept.

| Task | Description | Accept |
| --- | --- | --- |
| T6.1 | Spec from usage only: published properties and events set in `.lfm` files and accessed in code, value parsing and range rules observed by running the current build | Spec reviewed |
| T6.2 | New package `catoedits` providing the same class names and published properties so every `.lfm` streams unchanged; built on LCL `TCustomEdit`/`TCustomUpDown` | All forms load (test that instantiates every form); value parsing tests; link map has no `enhedits` unit |

### W7. libsql (Modified Artistic License)

Used by `cu_database.pas`, `cu_planet.pas`, `cu_fits.pas`; SQLite comes from the system.

| Task | Description | Accept |
| --- | --- | --- |
| T7.1 | Exercise MAL §9a: add a fork notice stating NavCeleste distributes libsql under GPL-3.0-or-later; remove the Zeos-derived `libmysql.pas` and the MySQL backend from the macOS build | Notice in `NOTICES.txt`; build passes; database features work on SQLite |
| T7.2 (later) | Optional migration to FPC `sqldb` + `SQLite3Conn` to drop libsql entirely | Database tests pass |

### W8. Ambiguous grants in project code

| Task | Description | Accept |
| --- | --- | --- |
| T8.1 | `indiclient` (5 units) and `fu/pu_config_system.pas` truncate “or later”. Document the project-wide grant (`skychart/gpl.txt`, `system_integration/MacOSX/readme.txt`, Patrick Chevalley as author) in provenance and add SPDX headers; ask upstream to confirm (owner's message) | Provenance memo; **OWNER** accepts the interpretation |
| T8.2 (fallback, **clean-room**) | If not accepted: reimplement the INDI client from the INDI protocol specification (XML over TCP) | INDI mount control works against the INDI simulator in tests |
| T8.3 | SOFA-derived `sofa_*` routines in `u_projection.pas` / `skylibcat.pas` (`sofa_c2s`, `sofa_S2C`, `sofa_rxp`, `sofa_Rz`, …): rename to neutral names and reimplement from the underlying vector and matrix definitions | Unit tests against known values; no `sofa_` identifiers |
| T8.4 | Small undocumented pieces (TASS17/GUST86 translations, VI/42 program, `poly.c`, `tzutil.pas`, `vosamp`, headerless units): record origin, add SPDX headers where the project is the author, and reimplement from the published papers only if the owner asks | Provenance entries; REUSE lint clean |

### W9. Lazarus components kept

| Task | Description | Accept |
| --- | --- | --- |
| T9.1 | RemObjects Pascal Script: add the required credit (“made using RemObjects Pascal Script”, with URL) to the About box and `NOTICES.txt`; alternatively remove the scripting feature if the owner prefers | Credit visible in About |
| T9.2 | SynEdit: record the election of GPL under its MPL/GPL dual license | Notice |

### W10. Data

| Task | Description | Accept |
| --- | --- | --- |
| T10.1 | Provenance manifest `data/PROVENANCE.json` and a CI check that every shipped data file is listed (license, origin, checksum, pipeline) | Check fails today on the undocumented files |
| T10.2 | Earth maps: regenerate `earthmap1k/4k.jpg` from NASA Blue Marble (public domain) | Pipeline + manifest entries |
| T10.3 | Planet and moon textures: USGS Astrogeology / NASA PDS global mosaics (public domain) per body; where none fit, CC-BY-4.0 sources with attribution; keep the Jupiter HST OPAL map (credit) | Every texture listed with license; visual check in the VM |
| T10.4 | Milky Way (`cat/milkyway`, `data/milkyway`): regenerate from Gaia DR3 star density (ESA/Gaia/DPAC, CC BY-SA 3.0 IGO) or another permissive survey; or obtain permission (**OWNER**: Mellinger, PP3) | Pipeline + attribution |
| T10.5 | Constellation figures: remove Rey, Tirion and Astronomy Magazine line sets; keep IAU and project defaults; optionally import sky cultures from sources whose licenses are verified compatible | Files gone or replaced; UI options updated |
| T10.6 | Variable-star and asteroid data (GCVS-derived `data/varobs`, `united.txt`, LCDB, AAVSO/VSX samples): verify terms; ship only with documented permission, otherwise download at first use on user request | Manifest entries or removal |
| T10.7 | Attribution for kept data: OpenNGC (CC-BY-SA-4.0, note of conversion, and a notice inside `cat/openngc`), Gaia DR3 and CDS (`cat/xhip`), JPL DE440 and NAIF, IERS, MPC, Espenak eclipse catalogs, themes (MIT + LGPL-3.0 Breeze with the SVG sources) | `NOTICES.txt` complete; checked by a test |

### W11. Prebuilt binaries (packaging repo)

| Task | Description | Accept |
| --- | --- | --- |
| T11.1 | Build OpenSSL 3.5 LTS from a pinned, hashed release tarball in the build VM (`Configure darwin64-arm64-cc shared`, macOS 11 target, `@rpath` install names); drop `openssl-mac-arm64.tgz` | HTTPS downloads work; tarball in the source archive |
| T11.2 | Build xplanet from SVN r224 (or a newer pinned revision), libjpeg 9f and libpng from pinned tarballs, linking macOS's zlib; macOS 11 minimum; drop `xplanet-mac-arm64.tgz` | `xplanet` `minos 11.0`; planet images render; sources in the archive; `UNRESOLVED` markers gone |

### W12. Rebrand to NavCeleste

The owner lifted W12 and cleared O2 on2026-11-09. The complete [Cartes #92](https://github.com/pu-shd/navceleste/issues/113) upstream merge
and4.3-5056-c2 VM/native gate passed before rebrand edits. Keep product identity
in one branding unit and use translation overlays, preserving upstream PO bytes.
T12.6 notices/CHANGES remain unchanged; the upstream-file footprint is allowlisted.
Icon, release-note and DMG README outputs remain drafts for owner review.

| Task | Description | Accept |
| --- | --- | --- |
| T12.1 | Product naming: `NavCeleste.app` (and the varobs companion), bundle IDs under the owner's prefix, executable names, DMG and asset names, Info.plist (`CFBundleName`, copyright “NavCeleste contributors; based on SkyChart © Patrick Chevalley and contributors”) | No product naming of SkyChart/Cartes du Ciel outside attribution |
| T12.2 | New icons that fill the squircle for macOS 26 (Tahoe) and later; catgen and varobs icons | Icons reviewed by the owner; [approved; production integration accepted](t12.2-icons-handoff.md) |
| T12.3 | UI strings and translations: use references to the canonical branding unit and a product-name translation overlay; preserve upstream `.po` bytes and author credits. About lists upstream authors, NavCeleste contributors and required credits | Translation files updated; About shows attribution |
| T12.4 | Private data directory `~/Library/Application Support/NavCeleste`, with a one-time offer to import settings and user catalogs from `…/skychart` | Import tested on a VM with an existing SkyChart profile |
| T12.5 | Network identity: user agent, help and update URLs point to NavCeleste; no requests attributed to SkyChart's servers except documented data sources | Grep plus a test of the user-agent string |
| T12.6 | GPL §5 notices: a `CHANGES.md` and a modification notice in each modified file (“Modified by catoastro contributors, 2026”; landed during the current run under the working name, and preserved unchanged during the rebrand by the latest owner instruction) | REUSE and a script check modified files carry notices |
| T12.7 | Packaging repo: rename artifacts and release notes (“NavCeleste, a modified version of SkyChart; not endorsed by its authors”), DMG README, release record schema fields | Release notes and DMG README reviewed by the owner |
| T12.8 | Repository and identifier rename: rename `pu-shd/catoastro` to `pu-shd/navceleste` (GitHub keeps a redirect; never reuse the old name); update the fork URL in `upstream.lock.json`, CI workflows and the deploy-key title; rename the secret to `NAVCELESTE_SOURCE_SSH_KEY` together with [Cartes #56](https://github.com/pu-shd/navceleste/issues/112); rename the packaging branch `catoastro` to `navceleste`, the milestone to “NavCeleste 1.0”, the `catoastro` label, `docs/plans/catoastro-*.md` to `docs/plans/navceleste-*.md`, and code identifiers in `src/cartes` and tests; preserve the T12.6 notices and `CHANGES.md` byte for byte as required by the latest owner instruction; leave hashed or signed historical evidence unchanged and add a note mapping catoastro to NavCeleste | `git grep -i catoastro` finds only historical evidence and the mapping note; both CIs, `verify-inputs`, a VM build and the native test pass; fetching via the old repo URL still resolves through the redirect |

### W13. Compliance outputs

| Task | Description | Accept |
| --- | --- | --- |
| T13.1 | `LICENSES/` and generated `NOTICES.txt` inside the DMG and as a release asset, built from the REUSE data and the provenance manifests | Test asserts every required credit and license text is present |
| T13.2 | SBOM (SPDX 2.3 JSON) per release from the lock files, provenance manifests, and link maps | SBOM attached to the release; validated in CI |
| T13.3 | Source tarball contains the fork commit, Lazarus, FPC, OpenSSL, xplanet, libjpeg, libpng, data pipelines and their input manifests | `check_source_archive` extended and passing |
| T13.4 | Close every `license_review` item as `approved` with a pointer to its provenance record | Publish gate passes |

### W14. Release

| Task | Description | Accept |
| --- | --- | --- |
| T14.1 | Full release run for NavCeleste 1.0: prepare (non-provisional), build, candidate test, sign, notarize, final clean-VM test, `publish --dry-run` | All stages complete; **OWNER** answers the manual questions and approves publishing |

### W15. Routine upstream tracking ([Cartes #120](https://github.com/pu-shd/navceleste/issues/118))

Follow [docs/upstream-merge.md](../upstream-merge.md) for every incoming tag.
Weekly and manual detection uses only the default token with `contents: read`
and `issues: write`; one issue per newer tag, updated on repeat, no PR or merge.
Versioned relevance rules and the offline 4.3-5054→4.3-5056 golden fixture cover
replaced code, shipped/retired data, security and the 17 rebrand paths. Bug and
security fixes receive prompt review; features are assessed for relevance;
replaced areas or data require owner approval.

Mirror whole tags as `upstream/<tag>` and merge through fork-main PRs, never
cherry-picks. Revert unwanted changes with a recorded reason. Require incoming-
delta license scans, SPDX/REUSE metadata for new files, provenance for new data,
all fork gates, a packaging pin PR into `navceleste`, and a full VM build plus
automated native tests. Ambiguous rights go into `license_review`, never an
unjustified allowlist. Use the fork's CI-published Markdown/JSON footprint report
before resolving conflicts. Preserve the clean-room operating rule above.

The [Cartes #92](https://github.com/pu-shd/navceleste/issues/113) merge of 4.3-5056 is the completed end-to-end exercise; the procedure links
its fork/packaging PRs, all gates and accepted c2 VM/native evidence. Keep
[the upstream-message draft](navceleste-upstream-message.md) current with original
fixes worth offering. Drafts only; the owner sends them. W15 does not authorize
new upstream merges or any release stage. See [W15 handoff](w15-handoff.md) for
deployed workflow and fixture CI evidence when accepted.

## Schedule and dependencies

```
Phase 0  T0.1 (owner) ─► T0.2 ─► T0.3 ─► T0.4, T0.5, T0.6, T0.7
Phase 1  (parallel after T0.3; each needs its test vectors first)
         W1  T1.1 ║ T1.2
         W2  T2.1 ─► T2.2
         W3  T3.1            (T3.2 optional)
         W4  T4.1 ─► T4.2 ─► T4.3
         W5  T5.1 ─► T5.2    (clean-room)
         W6  T6.1 ─► T6.2    (clean-room)
         W7  T7.1            (T7.2 later)
         W8  T8.1, T8.3, T8.4 (T8.2 only if needed)
         W9  T9.1, T9.2
         W10 T10.1 ─► T10.2 … T10.7
         W11 T11.1, T11.2    (packaging repo)
Phase 2  W12 rebrand (starts after most Phase 1 code merges, to limit conflicts;
         T12.2 icons and T12.4 can start earlier)
Phase 3  W13 compliance outputs ─► W14 release
```

Suggested pool allocation for Phase 1: implementers on W1, W2, W4, W6 (largest); one on W3
+ W7 + W8; the data engineer on W10; the verifier rotating through builds; W11 to whoever
finishes first.

## Owner decisions and actions

| ID | Decision or action | Needed by |
| --- | --- | --- |
| O1 | Create `pu-shd/catoastro`; bundle-ID prefix; website and source-request contact | T0.2 |
| O2 | Name clearance for “NavCeleste” (trademark search in the US/EU; App Store, Mac App Store and GitHub collisions; note the similarly named celestial-navigation apps such as “Celestial Nav”) | T12.1 |
| O3 | Whether to rely on the MPL-1.1 → MPL-2.0 path (T1.1) in addition to replacing IPro | before release |
| O4 | Accept the “or later” interpretation for indiclient and config units (T8.1), or fund T8.2 | before release |
| O5 | Keep or drop Pascal Script scripting (T9.1); want DSS CD-ROM support back (T3.2)? | Phase 1 |
| O6 | Send one message to Patrick Chevalley: announce the fork and its name, offer patches 0001/0002 and future fixes, ask about plan404 and getdss terms, IPro, the truncated “or later” lines, and data sources (Milky Way, textures, constellation figures). Positive answers can retire tasks early | any time |
| O7 | Optional legal review of `docs/licenses.md` and this plan's interpretations | before release |
| O8 | Approve the icon, About box, release notes, and the final publish | Phase 2–3 |
| O9 | Whether to also rename the packaging repository `pu-shd/cartes` (its name comes from “Cartes du Ciel”) | T12.8 |

## Risks

| Risk | Mitigation |
| --- | --- |
| Clean-room contamination (implementer saw encumbered code) | Separate sessions and worktrees without the encumbered paths; reviewer checks specs; provenance attestations |
| Behavior regressions in replaced components | Tests and recorded vectors before changes; native candidate test each PR; manual test at milestones |
| Planet accuracy outside the JPL span | T4.2 accuracy targets enforced by tests; DE441 download for full precision |
| Larger download from wider ephemeris span | Trim to needed bodies; offer DE441 as an optional download |
| MPL-1.1 interpretation disputed | T1.2 removes IPro regardless |
| Upstream divergence makes merging hard | Keep changes in focused commits; merge upstream tags deliberately; offer generally useful fixes upstream |
| Trademark conflict with the new name | O2 before any public announcement |
| Data replacements look worse than originals | Owner review of textures and Milky Way rendering before release |

## Appendix: inventory of encumbered code

Forbidden in the link maps of shipped binaries once the corresponding task lands (T0.4):

| Component | Path in upstream tree | Units or symbols to forbid | Resolved by |
| --- | --- | --- | --- |
| TurboPower IPro | Lazarus `components/turbopower_ipro` | `IpHtml`, `IpMsg`, `IpUtils`, `IpFileBroker` (class `TIpHtml*`) | T1.2 |
| destructor.de XML parser | `skychart/component/xmlparser` | `LibXmlParser`, `LibXmlComps` | T2.2 |
| getdss | `skychart/library/getdss` | `libgetdss.dylib` | T3.1 |
| plan404 | `skychart/library/plan404` | `libplan404.dylib` | T4.3 |
| mrecsort | `skychart/component/mrecsort` | `mwFixedRecSort`, `mwCompFrom`, `mrecsort` | T5.2 |
| enhedits | `skychart/component/enhedits` | `enhedits`, `enhedit` (package unit) | T6.2 |
| Zeos-derived MySQL binding | `skychart/component/libsql/libmysql.pas` | `libmysql`, `pasmysql` | T7.1 |
| SOFA-derived names | `skychart/u_projection.pas`, `skychart/library/catalog/skylibcat.pas` | identifiers `sofa_*` | T8.3 |

Already verified absent (no action): Lazarus FreeType port and Cairo canvas classes are not
linked into `skychart`.

Kept, with obligations (W7, W9, W10, W13): Synapse (BSD-3 notice), BGRABitmap (LGPL-3.0
with linking exception), CALCEPH (elect CeCILL-2.1), HEALPix (GPL-2.0+), WCSTools libwcs
(LGPL-2.1+), multiframe and uniqueinstance (modified LGPL), SynEdit (GPL elected), Pascal
Script (credit), libsql (GPL via MAL §9a), `u_290.pas` (GPL-3.0+), FPC RTL and LCL
(static-linking exception), OpenSSL (Apache-2.0), xplanet (GPL-2.0+), libjpeg (IJG credit),
libpng, FreeFont (GPL-3.0+ with font exception).
