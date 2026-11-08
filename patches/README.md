# Patches

Numbered `NNNN-description.patch` files applied with `git apply` to the source named in
their `upstream.lock.json` entry, in filename order. Every file here must be listed in the
lock with its SHA-256; untracked or modified patches stop the fetch.

| Patch | Why |
| --- | --- |
| `0001-bgrabitmap-qualify-gradient-direction.patch` | FPC 3.2.3 (needed to link Cocoa apps with the current Apple linker) adds `gdHorizontal`/`gdVertical` to `FPCanvas`, shadowing the LCL values in the bundled BGRABitmap's `bgracanvas.pas`. Qualifies them as `BGRAGraphics.gd…`; identical meaning on every FPC version. Candidate for upstreaming. |
| `0002-macos-load-bundle-libraries-from-appdir.patch` | The notarized (hardened runtime) app could not load its own dylibs: `dlopen` of a bare name no longer searches the current directory, so skychart stopped at "Could not load libcdcwcs". Adds `LoadAppLibrary` (macOS: load from `Appdir` first, then the bare name; other platforms unchanged) and uses it at all seven `LoadLibrary` call sites. Found by the final test in the clean VM. Candidate for upstreaming. |
