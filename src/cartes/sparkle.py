"""Install the pinned Sparkle framework for informational updates on macOS."""

from __future__ import annotations

import plistlib
import shutil
from pathlib import Path

from cartes import config
from cartes.errors import IntegrityError

FEED_ROOT = "https://pu-shd.github.io/celeste/"


def enabled(version: str) -> bool:
    product = config.PRODUCT_VERSION_RE.fullmatch(version)
    if product is None:
        return False
    base = tuple(int(part) for part in product["base"].split("."))
    return (*base, int(product["n"])) >= (1, 0, 0, 11)


def install(sources: Path, app: Path, version: str) -> None:
    runtime = sources / "sparkle-runtime"
    source_license = sources / "sparkle/LICENSE"
    if (runtime / "LICENSE").read_bytes() != source_license.read_bytes():
        raise IntegrityError("Sparkle archive license differs from its corresponding source")
    contents = app / "Contents"
    framework = runtime / "Sparkle.framework"
    if not framework.is_dir() or framework.is_symlink():
        raise IntegrityError("missing Sparkle framework in the locked runtime")
    shutil.copytree(framework, contents / "Frameworks/Sparkle.framework", symlinks=True)
    info = contents / "Info.plist"
    settings = plistlib.loads(info.read_bytes())
    prerelease = "-rc." in version
    settings["SUFeedURL"] = FEED_ROOT + ("appcast-rc.xml" if prerelease else "appcast.xml")
    settings["SUEnableAutomaticChecks"] = False
    settings["SUAllowsAutomaticUpdates"] = False
    info.write_bytes(plistlib.dumps(settings))
