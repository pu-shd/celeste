<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Legacy native runtime archives

Seven legacy OpenSSL, SQLite and Xplanet binary archives leave the source tree.
The Apple Silicon candidate continues to build OpenSSL and Xplanet from its
pinned source inputs and uses the platform SQLite library. Linux continues to
use its normal build and runtime dependencies.

For a local Windows build, compile SQLite using the
[SQLite instructions](../../skychart/library/sqlite/Readme.txt) and compile
OpenSSL with the MinGW target for the same architecture. Use the OpenSSL version
in the packaging lock. The [historical OpenSSL recipe](../../skychart/library/openssl/make_openssl_windows.txt)
shows the two MinGW target names. Copy the resulting DLLs into a directory
outside the source tree and set `NAVCELESTE_WINDOWS_RUNTIME_DIR` to that path.
Include `sqlite3.dll` and the architecture-matching `libssl-3.dll` and
`libcrypto-3.dll` pair (`-x64` before `.dll` for win64). For external Xplanet
rendering, also supply a source-built `xplanet.exe`. The app retains native
planet rendering in either case.

Run `make install_win` or `make install_win64` from the source root after
compiling the application and native libraries. On Windows, `install.cmd`
uses the same installer through MinGW Bash. Use the corresponding MinGW
`strip` on `PATH`. The installer checks the required DLLs before creating the
destination. These commands stage locally supplied outputs. A Windows
redistribution would require its own pinned build and corresponding-source
package.
