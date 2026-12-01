<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Independent pinned HTTPS validation ([Cartes #122](https://github.com/pu-shd/celeste-archive/issues/119))

The original single-endpoint gate rejected c73 and4.3-5056-c1 after three HTTP500
responses. The original pinned payload later passed unchanged in fresh VMs;
4.3-5056-c2 passed the complete original gate before any rebrand change.

The replacement requires at least one exact, certificate-verified payload from
three independent hosts and rejects any HTTP200 wrong-byte result or failed
TLS verification, even when another host succeeds. It retains the original
OpenSSL LICENSE pin and adds fixed historical GNU Hello and Python release
signature files as opaque byte fixtures. These are not executed or used as
cryptographic signature verification. URLs, lengths and SHA256 values are in
tests/https/expected.json; no downloaded payload ships with the application.

TLS uses the actual bundled source-built OpenSSL3.5.9 client, explicit peer
verification, the guest's public /etc/ssl/cert.pem trust bundle, and the existing
Synapse SSL_set1_host path. The observer captures the handshake result before
Synapse closes/deinitializes its SSL object. A later GetVerifyCert call would
return its no-object sentinel rather than the completed verification status.
Every request reports status, public diagnostic response headers (including
server and x-github-request-id), a hex encoding of at most512 response bytes,
and certificate/byte results. Cookie/authentication headers are not recorded.
The four-attempt bound uses5,20,60second backoff. Missing results fail closed.

The mandatory pure policy harness runs on macOS/ARM64 Linux containers and has
13 checks, including all endpoints unavailable, wrong bytes/certificate failure
before or after a good result, partial outage recovery and bounded retry timing.
Recorded actual native vectors additionally cover five loopback TLS cases:
all HTTP500 (reject), correct+wrong bytes (reject), correct+untrusted certificate
(reject), HTTP500+correct (accept), correct+wrong hostname (reject). They exercise
real bundled OpenSSL, including certificate/hostname validation and exact512-byte
failure diagnostics. Five cases pass; actual delays were170/85seconds for the
two-/one-endpoint outage cases. Test CA/private keys exist only in the throwaway
VM and are neither committed nor exported. tools/testing/https_fixture.py is
the loopback server preferred source.

Prototype evidence is in work/catoastro-execution/122-native-tls-mock-results.json,
122-https-live-native-report-3.json and the individual native report/log files.
Packaging integration of these reports into the normal build and native
candidate report, exact-head CI and the full versioned VM/native run remain
required before [Cartes #122](https://github.com/pu-shd/celeste-archive/issues/119) acceptance. No existing gate is removed or relaxed.
