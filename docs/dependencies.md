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
| `install_darwin.sh` | Builds the “Cartes du Ciel” folder: `skychart.app`, `varobs.app`, five dylibs beside the apps, OpenSSL into `skychart.app/Contents/Frameworks`, xplanet into `data/planet` | Run unchanged by `make install` in the build VM (or build account) |
| `tools/install_*_darwin.sh` | Data, documentation, and nonfree files | `install_data`, `install_doc` only |
| `install_darwin_cat*.sh`, `*_pict.sh`, `*_spice_*.sh` | Optional large catalog/picture/ephemeris packages | Out of scope for the first release |

## Toolchain

| Component | Version | Source |
| --- | --- | --- |
| Free Pascal | 3.2.3 (aarch64-darwin), `fixes_3_2` at `12e49a77…` | Built from source in the golden VM image, bootstrapped with Homebrew's 3.2.2 (then uninstalled); the compiler hash is recorded per build |
| Lazarus / LCL | 4.8, cocoa widgetset, commit `62c14a4d…` | Built from the pinned GitLab tag inside the golden VM image (or by the build account) |
| Developer tools / SDK | Command Line Tools 27.2 (VM) or Xcode 27.2 (user backend) / macOS SDK 27.2 | `xcrun --sdk macosx` is used explicitly because the Command Line Tools `MacOSX.sdk` link on the operator's Mac is broken |
| Build macOS | 27.2 (VM guest, from IPSW `26B123`) or 27.0 (operator's Mac) | `toolchain.lock.json` |

### Build VM inputs (`toolchain.lock.json` → `vm`)

| Input | Pin | Verified by |
| --- | --- | --- |
| Tart 2.41.1 | `tart.tar.gz` SHA-256 `e680a734…` | Hash, `codesign --verify --strict`, Team ID `9M2P8L4D89`, Gatekeeper “Notarized Developer ID”. License FSL-1.1-ALv2 (internal use permitted; copyright now OpenAI). |
| macOS 27.2 IPSW (`26B123`) | Apple CDN URL, SHA-1 `617360e5…` from Apple's IPSW catalog (`mesu.apple.com`) | Hash; the Virtualization framework also validates Apple's signature on restore |
| Homebrew 7.0.12 | `Homebrew.pkg` SHA-256 `a9825310…` | Hash on the Mac; `pkgutil --check-signature` (Developer ID + notarized) on the Mac and in the guest |
| Command Line Tools | Whatever `softwareupdate` offers for the guest macOS | Detected version must match `developer_tools.command_line_tools` |
| `fpc` formula (bootstrap only) | Current Homebrew bottle | Used once to compile the locked FPC, then uninstalled |
| FPC source | `fixes_3_2` commit `12e49a77…` | Fetched by commit on the Mac (no execution), license files checked, snapshot hashed into the golden image name; detected version must equal 3.2.3 |

The golden image name hashes all of these plus `vm/provision.sh`, so any change produces a
new image instead of mutating an existing one.

`toolchain.lock.json` is `provisional` until a native build and test with exactly these
versions succeeds.

### First native build (2026-11-07, build VM, macOS 27.2, CLT 27.2)

* SkyChart needs much more of Lazarus than `lazbuild`: the cocoa LCL, `lazcontrols`,
  `synedit`, `turbopower_ipro`, `printers`, `cairocanvas`, `PascalScript`, `ideintf`, and
  `tools/svn2revisioninc`. Building `lazbuild lcl basecomponents bigidecomponents tools`
  with `LCL_PLATFORM=cocoa` produces all of them (93 s in the VM). Lazarus 4 keeps
  `ideintf` under `components/`; SkyChart's makefile still lists the old path, which is
  harmless.
* Upstream's `install_darwin.sh` uses `$destdir` unquoted, so the install prefix must not
  contain spaces (`stage/skychart`, renamed to “Cartes du Ciel” on transfer).
* **Resolved blocker:** with FPC 3.2.2 every SkyChart unit compiles, but linking fails with
  `ld: malformed method list atom ... (cocoawsextctrls.o), fixups found beyond the number
  of method entries`. FPC 3.2.2 emits Objective-C method lists the current Apple linker
  (ld-27106.1) rejects, and `-ld_classic` is gone ("no longer supported and will be
  ignored"). FPC 3.2.3 from `fixes_3_2` (commit `12e49a77…`) links SkyChart, `varobs`, and
  `catgen` with the current linker. Its `FPCanvas` adds `gdHorizontal`/`gdVertical`, which
  needs one three-line patch to the bundled BGRABitmap (`patches/0001-…`). Result: all
  Mach-O files arm64, system frameworks only, minimum macOS 11.0, 120 MB installed.
* SkyChart's component makefiles call `fpc` from `PATH`, so the bootstrap compiler must
  not remain installed (provisioning uninstalls it and checks `command -v fpc`).

### Hardened runtime (2026-11-08, final test in the clean VM)

* The notarized build launched but loaded none of its own dylibs and stopped at
  "Could not load libcdcwcs" (SkyChart's `--verbose` trace ends at `Load cdcwcs`).
  SkyChart calls `LoadLibrary('libcdcwcs.dylib')` with a bare name after changing to its
  folder; under the hardened runtime `dyld` no longer searches the current directory (nor
  `~/lib`). The unsigned candidate was unaffected, which is why only the final test caught
  it.
* `patches/0002-…` adds `LoadAppLibrary` (macOS: `slash(Appdir)+name` first, then the bare
  name) at all seven `LoadLibrary` calls. With a Developer ID, hardened-runtime signature
  all five bundle dylibs and OpenSSL load, and start-up continues past `Main Init`.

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
