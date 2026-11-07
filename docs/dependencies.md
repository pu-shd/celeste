# Upstream dependency inventory (Phase 1)

Inventory of SkyChart `4.3-5054` (commit `b2e4038f70bdff0cf994846aea39dff2c05a03bc`, tag
object `09157191…`, tagged 2026-10-26) taken from source inspection. **Items marked
“confirm natively” come from reading the build scripts and have not yet been checked
against a native build.**

## Selected upstream version

Upstream publishes rolling `4.3-NNNN` beta tags; `4.3-5054` was the newest tag on
2026-11-07 (upstream `master` was two commits ahead at `96b9810c`, untagged). The
`V42`/`V40` tags are 4.2-era releases and do not build against current Lazarus.
Packaging follows tags only, never branch heads.

## Build entry points read

| Upstream file | What it does | Used by Cartes |
| --- | --- | --- |
| `buildpkg_macarm.sh` | `configure target=aarch64-darwin`, `make CPU_TARGET=aarch64` with `fpcopts="-CX -XX -Xs -Cs8388608"`, `make install install_data install_doc install_nonfree`, then `packagesbuild` and `hdiutil` | Reimplemented in `src/cartes/build.py` without `install_nonfree`, `packagesbuild`, `/tmp/skychart`, or `last.build` state |
| `configure` | Generates `Makefile.fpc` from `Makefile.in` via `fpcmake`; needs `fpcbin`, `fpc` (FPCDIR) and `lazarus` paths | Called with explicit paths; its `locate` fallbacks and interactive prompts are never reached |
| `install_darwin.sh` | Builds the “Cartes du Ciel” folder: `skychart.app`, `varobs.app`, five dylibs beside the apps, OpenSSL into `skychart.app/Contents/Frameworks`, xplanet into `data/planet` | Run unchanged by `make install` as the build account |
| `tools/install_*_darwin.sh` | Data, documentation, and nonfree files | `install_data`, `install_doc` only |
| `install_darwin_cat*.sh`, `*_pict.sh`, `*_spice_*.sh` | Optional large catalog/picture/ephemeris packages | Out of scope for the first release |

## Toolchain

| Component | Version | Source |
| --- | --- | --- |
| Free Pascal | 3.2.2 (aarch64-darwin) | Homebrew bottle; the compiler hash is recorded per build |
| Lazarus / LCL | 4.8, cocoa widgetset, commit `62c14a4d…` | Built from the pinned GitLab tag by the build account |
| Xcode / SDK | 27.2 / macOS SDK 27.2 | Build Mac; `xcrun --sdk macosx` is used explicitly because the Command Line Tools `MacOSX.sdk` link on the build Mac is broken |
| Build macOS | 27.0 | Build Mac |

`toolchain.lock.json` is `provisional` until a native build and test with exactly these
versions succeeds.

## Libraries in the distribution

| File | Built from | Loaded how | License |
| --- | --- | --- | --- |
| `libcalceph.dylib` | `skychart/library/calceph` (C) | `dlopen` by leaf name | CeCILL-C/CeCILL-B/LGPL (calceph) — confirm |
| `libcdcwcs.dylib` | `skychart/library/wcs` (C, WCSTools) | leaf name | LGPL (`COPYING`) |
| `libchealpix.dylib` | `skychart/library/chealpix` (C) | leaf name | GPL-2.0 — confirm |
| `libgetdss.dylib` | `skychart/library/getdss` (C) | leaf name | confirm |
| `libplan404.dylib` | `skychart/library/plan404` (C) | leaf name | confirm |
| `libssl.3.dylib`, `libcrypto.3.dylib` | **prebuilt**, `system_integration/MacOSX/data/openssl-mac-arm64.tgz` | synapse, by name | Apache-2.0; version unknown |
| `xplanet`, `libjpeg.9`, `libpng16.16`, `libz.1` | **prebuilt**, `xplanet-mac-arm64.tgz` | executed by skychart | GPL-2.0+ (xplanet) and permissive libraries |
| `libpasspice.dylib` | not shipped (libpasastro) | optional, “deprecated” in code | — |
| Free Pascal RTL, LCL | statically linked | — | modified LGPL with static-linking exception |

Prebuilt binaries are pinned by hash in `upstream.lock.json` and fail the fetch if they
change. Their corresponding source is still **unresolved** (see `license_review` in the
lock); xplanet's GPL source obligation must be met before binaries are distributed
outside the team.

## Runtime layout and open questions (confirm natively)

* skychart finds its data by locating `data/planet` beside the `.app` (`pu_main.pas`
  `GetAppDir`), falling back to `/Applications/Cartes du Ciel`. The distribution is
  therefore the whole folder, shipped in a DMG for drag-install.
* After start-up skychart `chdir`s to that folder and loads its dylibs by leaf name.
  Whether dyld still finds leaf-name libraries in the current directory under the
  hardened runtime on macOS 27 is **the main open question**. If it does not, add a
  patch that loads them by absolute path built from the app directory.
* Library validation under the hardened runtime requires every loaded dylib to be signed
  by the same Team ID. The signing stage signs all of them; `structural_checks` rejects
  linked libraries outside the bundle and system locations, such as Homebrew paths.
* `install_nonfree` installs `data/quicksat` including a Windows `quicksat.exe`; it is
  excluded, and the structural test fails if `data/quicksat` appears.
