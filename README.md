# Celeste packaging

Build, sign, and notarize Celeste for Apple Silicon Macs. Celeste is an
independent fork of SkyChart / Cartes du Ciel by Patrick Chevalley and contributors.
[Celeste user guide](https://github.com/pu-shd/celeste/blob/main/README.Celeste.md) ·
[SkyChart project](https://www.ap-i.net/skychart)

The `pu-shd/celeste` repository holds app source on `main` and these tools on
`packaging`. The lockfiles pin source, toolchain, and vendored inputs. CI verifies
the inputs and runs tests. Build on an Apple Silicon Mac in a disposable VM.
Use the operator's Keychain to sign and notarize on the host.
[Repository layout](docs/provenance/repository-consolidation.md)

## Run the checks

```zsh
brew install uv fpc
./scripts/bootstrap.sh --dev   # .venv from uv.lock
./scripts/test.sh              # container suite (docker-compose)
./scripts/test.sh --local      # same checks in .venv
.venv/bin/python -m cartes verify-inputs   # fetch + verify pinned upstream inputs
```

## Guides

- [Build and test](docs/build.md) · [Fresh checkout and recovery](docs/development-recovery.md)
- [Prepare a release](docs/release.md) · [Signing credentials](docs/signing.md) ·
  [Recover from an interruption](docs/recovery.md)
- [Integrate SkyChart updates](docs/upstream-merge.md) · [Dependency inventory](docs/dependencies.md) ·
  [Original license review](docs/licenses.md) · [Implementation status](IMPLEMENTATION.md)

## Download site

`website/` is published through GitHub Pages after changes merge into
`packaging`. The page reads published GitHub Releases and selects the newest
stable and `rc.N` tags independently. It links each matching Apple Silicon DMG
and its release notes.

Run `node --test tests/website/*.test.mjs` to test the release selection locally.
Preview the site with `python3 -m http.server 8000 --directory website`.

## License

The packaging tools use GPL-2.0-or-later. Each release includes its component
licenses and notices. Publication records live in `releases/`.
