"""Move a verified folder candidate into a relocatable application bundle."""

from __future__ import annotations

from pathlib import Path

from cartes import branding, config
from cartes.errors import IntegrityError
from cartes.runner import Runner

RENDERER = Path("data/planet/xplanet")
RENDERER_LIBRARIES = tuple(
    RENDERER.parent / name for name in ("libjpeg.9.dylib", "libpng16.16.dylib")
)


def enabled(version: str) -> bool:
    """Earlier release candidates retain their original distribution layout."""
    product = config.PRODUCT_VERSION_RE.fullmatch(version)
    if product is None:
        return False
    major, minor, patch = (int(part) for part in product["base"].split("."))
    return (major, minor, patch, int(product["n"])) >= (1, 0, 0, 10)


def bundle_path(relative: Path, identity: branding.Identity) -> Path:
    main, *companions = identity.applications
    contents = Path(main.bundle_name) / "Contents"
    if relative.parts[0] == main.bundle_name:
        return relative
    if relative == RENDERER or relative.parts[0] in {app.bundle_name for app in companions}:
        return contents / "Helpers" / (relative.name if relative == RENDERER else relative)
    if relative in RENDERER_LIBRARIES or (
        relative.parent == Path() and relative.suffix == ".dylib"
    ):
        return contents / "Frameworks" / relative.name
    return contents / "Resources" / relative


def packaged_app(dist: Path, identity: branding.Identity) -> Path:
    main = dist / identity.applications[0].bundle_name
    if sorted(dist.iterdir()) != [main] or not main.is_dir() or main.is_symlink():
        raise IntegrityError("standalone distribution must contain exactly the Celeste application")
    missing = [
        name
        for name in ("data/constellation", "LICENSES", "NOTICES.txt")
        if not (dist / bundle_path(Path(name), identity)).exists()
    ]
    if missing:
        raise IntegrityError(f"standalone application is missing resources: {missing}")
    return main


def embed(runner: Runner, dist: Path, identity: branding.Identity) -> Path:
    """Relocate a fresh, writable copy of a verified candidate before signing."""
    main = dist / identity.applications[0].bundle_name
    if not main.is_dir():
        raise IntegrityError("folder candidate is missing its main application")
    placements = [RENDERER, *RENDERER_LIBRARIES]
    placements.extend(path.relative_to(dist) for path in sorted(dist.iterdir()) if path != main)
    moves = [(dist / path, dist / bundle_path(path, identity)) for path in placements]
    for source, target in moves:
        if not source.exists() or source.is_symlink() or target.exists() or target.is_symlink():
            raise IntegrityError(f"cannot embed {source.name} at {target.relative_to(dist)}")
    renderer = dist / RENDERER
    runner.run(
        [
            "/usr/bin/install_name_tool",
            "-rpath",
            "@executable_path",
            "@executable_path/../Frameworks",
            str(renderer),
        ]
    )
    for source, target in moves:
        target.parent.mkdir(parents=True, exist_ok=True)
        source.rename(target)
    return packaged_app(dist, identity)
