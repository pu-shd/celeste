<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# OpenSSL source build (T11.1)

The former openssl-mac-arm64.tgz contained OpenSSL3.4.0 binaries with an
unresolved reproducible source recipe. It is removed. The replacement is
OpenSSL3.5.9 LTS from the official release archive, SHA256
603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a:
https://github.com/openssl/openssl/releases/download/openssl-3.5.9/openssl-3.5.9.tar.gz
The release uses Apache-2.0. Its complete original archive is retained as a
corresponding-source snapshot. The root packaging lock and recipe govern the
pinned input and compile it only in the throwaway Apple Silicon VM.

Configure uses darwin64-arm64-cc/shared, macOS11.0, and a private build prefix.
The build runs upstream self-tests, retains separate linker maps and checks
arm64, minimum OS, @rpath identities and linked system libraries. Every app and
native runtime harness now copies those source-built libraries from
CATOASTRO_OPENSSL_LIBDIR; there is no prebuilt archive fallback. Original
installer logic retains the project GPL-2.0-or-later grant; new helper/test code
is GPL-3.0-or-later. Only resolved deleted/annotated file exceptions are removed.

A mandatory Mac gate uses the actual Synapse HTTPS client and loaded OpenSSL
version API to fetch an immutable, pinned OpenSSL license file over HTTPS.
It requires the exact runtime version, HTTP200, byte count and SHA256, with
bounded attempts and explicit failures. The file and its checksum are tied to
the same verified original release archive. This checks HTTPS operation and
payload integrity; it does not claim additional certificate-policy behavior.
Linux retains its offline compiler-container checks; the new source-built
macOS dylibs and their HTTPS gate are validated in the VM.

Current status: implementation/preparation. Re-provisioning, the source-built VM
candidate, fork/packaging CI and final native acceptance evidence are pending.
No application signing, notarization, verification or publication stage is run.
