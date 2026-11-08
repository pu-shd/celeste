<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Linux compile gate (T0.7)

The Linux check builds cdc, varobs and catgen for AArch64 with LCL nogui in a
pinned Docker image. It builds FPC 3.2.3 from commit
`12e49a77d1c5b801fe8e4a2f77df27aa3dce848b` using the Debian bootstrap compiler,
and Lazarus 4.8 from `62c14a4d18c81f222127d42ce9b89b922c63fcbf`, matching the
macOS toolchain source pins. Native compiler target/version checks fail closed.
Both toolchain and application source execute only in the isolated Linux
container as an unprivileged account. No host credentials enter the image.
The application compile stage has no network access.

The gate starts with clean outputs and requires executable binaries plus parsed
ELF64/AArch64 headers for all three programs. Missing, empty, ambiguous or
wrong-architecture results fail. Tests were added before implementing the report
gate. CI uploads compile logs, individual ELF headers and the structured summary.
This is a compile check; native macOS automated and manual testing remain required.
