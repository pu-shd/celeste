# Cartes


Active development uses private `pu-shd/navceleste`: application branch `main`,
packaging branch `packaging`. See [repository consolidation](docs/provenance/repository-consolidation.md).

Packaging, signing, notarization, and release tooling for independent **Apple Silicon**
macOS builds of NavCeleste, a modified version of [SkyChart / Cartes du Ciel](https://www.ap-i.net/skychart) by Patrick
Chevalley. Application sources are pinned to the private `pu-shd/navceleste` fork; the upstream
base is recorded in the lock. Changes use reviewed fork PRs.

NavCeleste is independent and is not endorsed by the upstream authors. Product
identity and versions are defined once in the fork’s `skychart/cu_branding.pas`;
upstream translations are retained with separate product overlays.

## How it works

* `upstream.lock.json` pins SkyChart to an exact commit, plus hashes of the prebuilt
  binaries it vendors and its license files. `toolchain.lock.json` pins FPC, Lazarus
  (exact commit), Xcode, and the SDK.
* GitHub Actions validates inputs and runs the containerized test suite. It has no Apple
  or signing credentials.
* A local Apple Silicon Mac builds in a disposable macOS VM. Later owner-run signing,
  notarization, verification and publication record nonsecret evidence under `releases/`.

## Quick start

```zsh
brew install uv fpc
./scripts/bootstrap.sh --dev   # .venv from uv.lock
./scripts/test.sh              # container suite (docker-compose)
./scripts/test.sh --local      # same checks in .venv
.venv/bin/python -m cartes verify-inputs   # fetch + verify pinned upstream inputs
```

| Document | Contents |
| --- | --- |
| [docs/development-recovery.md](docs/development-recovery.md) | New-machine setup, candidate/input records, rebuild steps and the profile-baseline prerequisite |
| [docs/licenses.md](docs/licenses.md) | License review: findings, obligations, open questions for upstream |
| [docs/build.md](docs/build.md) | Build VM (or build account), boundary checks, provisional builds, candidate tests |
| [docs/signing.md](docs/signing.md) | Identity selection, notarization sequence, entitlements |
| [docs/release.md](docs/release.md) | End-to-end release and what a release contains |
| [docs/recovery.md](docs/recovery.md) | Interruptions, outages, credential changes, defective releases |
| [docs/dependencies.md](docs/dependencies.md) | Upstream dependency inventory and open questions |
| [IMPLEMENTATION.md](IMPLEMENTATION.md) | Plan and implementation status |

## Layout

```text
src/cartes/      release tooling (Python, stdlib + jsonschema)
scripts/         bash 3.2/zsh-compatible entry points (set -euo pipefail)
config/          JSON schemas and hardened-runtime entitlements
patches/         upstream patches, applied in order, hashes locked
releases/        committed release evidence (<version>/arm64.json)
tests/           pytest suite with mocked Apple/GitHub tools; run_checks.sh
```

## License

The tooling in this repository is GPL-2.0-or-later, matching SkyChart. Distributed builds
carry the licenses of their components; see the published license notices.
