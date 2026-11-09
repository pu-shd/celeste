# SPDX 2.3 build and release inventory

T13.2 generates an SPDX2.3 JSON asset from the exact upstream/toolchain locks,
every regular installed candidate file, data provenance and the complete passing
arm64 link-map gate. SHA256 identifies installed files and locked archive inputs;
Git commits identify source trees. Source archive checksums are explicitly distinct
from hashes of their installed products. SPDX package verification code includes
SHA1 of every regular file; symlinks and modes remain in the candidate manifest.
No personal host or guest build paths are emitted into the SPDX inventory.

The official unmodified schema and its CC-BY3 attribution are pinned in
sbom-schema.md. Local/CI tests require that schema and reject changed schema,
undefined license references, duplicate IDs and dangling relationships. Complete
original LicenseRef texts are embedded when referenced. Pending data and combined
license conclusions retain NOASSERTION; a successful schema validation does not
approve their redistribution. All original grants stay in full legal assets.

The normal build writes and validates the unsigned candidate SBOM as a built
output. Future final assembly regenerates it from the exact stapled tree only
after the corresponding DMG/manifest and native gates pass, preserving signed
file hashes. It adds SBOM and the prepared legal archive to checksums and future
release assets. These code paths are prepared for the owner; signing, notarization,
verification, publishing and release creation were not run for this work.

Tests use inert candidate data and maps, verify changed signed bytes produce new
hashes and a new namespace, require all mandatory arm64 maps, and reject changed
provenance data. A real VM/native build remains required for task acceptance.
