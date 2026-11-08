# Patches

Numbered `NNNN-description.patch` files applied with `git apply` to the source named in
their `upstream.lock.json` entry, in filename order. Every file here must be listed in the
lock with its SHA-256; untracked or modified patches stop the fetch.

| Patch | Why |
| --- | --- |
| `0001-bgrabitmap-qualify-gradient-direction.patch` | FPC 3.2.3 (needed to link Cocoa apps with the current Apple linker) adds `gdHorizontal`/`gdVertical` to `FPCanvas`, shadowing the LCL values in the bundled BGRABitmap's `bgracanvas.pas`. Qualifies them as `BGRAGraphics.gd…`; identical meaning on every FPC version. Candidate for upstreaming. |
