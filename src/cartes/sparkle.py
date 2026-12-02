"""Install the pinned macOS updater and sign verified disk images."""

from __future__ import annotations

import base64
import json
import os
import plistlib
import re
import shutil
import tempfile
from dataclasses import dataclass
from pathlib import Path

from cartes import archives, config
from cartes.errors import IntegrityError
from cartes.runner import Runner

FEED_ROOT = "https://pu-shd.github.io/celeste/"


@dataclass(frozen=True)
class UpdateSigning:
    account: str
    public_key: str


def _product_version(version: str) -> tuple[int, int, int, int] | None:
    product = config.PRODUCT_VERSION_RE.fullmatch(version)
    if product is None or int(product["n"]) > 255:
        return None
    major, minor, patch = (int(part) for part in product["base"].split("."))
    return major, minor, patch, int(product["n"])


def enabled(version: str) -> bool:
    product = _product_version(version)
    return product is not None and product >= (1, 0, 0, 11)


def _valid_base64(value: str, size: int) -> bool:
    try:
        decoded = base64.b64decode(value, validate=True)
    except ValueError:
        return False
    return len(decoded) == size and base64.b64encode(decoded).decode("ascii") == value


def signing_settings(repo_root: Path, version: str) -> UpdateSigning | None:
    product = _product_version(version)
    if product is None or not enabled(version):
        return None
    path = repo_root / "config/sparkle-updates.json"
    try:
        settings = json.loads(path.read_text())
        first = _product_version(settings["first_version"])
        account = settings["keychain_account"]
        key = settings["public_key"]
        if (
            first is None
            or first < (1, 0, 0, 11)
            or not re.fullmatch(r"[A-Za-z0-9._-]{1,100}", account)
            or not _valid_base64(key, 32)
        ):
            raise ValueError("invalid version, Keychain account, or public key")
    except (KeyError, OSError, TypeError, ValueError) as error:
        raise IntegrityError(f"invalid Sparkle signing configuration in {path}") from error
    return UpdateSigning(account, key) if product >= first else None


def install(sources: Path, app: Path, version: str, repo_root: Path) -> None:
    signing = signing_settings(repo_root, version)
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
    if signing is not None:
        settings["SUPublicEDKey"] = signing.public_key
        settings["SUVerifyUpdateBeforeExtraction"] = True
    info.write_bytes(plistlib.dumps(settings))


def sign_update(
    runner: Runner, runtime: Path, runtime_sha256: str, dmg: Path, signing: UpdateSigning
) -> str:
    with tempfile.TemporaryDirectory() as temporary:
        restored = Path(temporary) / "sparkle"
        archives.extract_sparkle(runtime, restored, runtime_sha256)
        generate, sign = restored / "bin/generate_keys", restored / "bin/sign_update"
        for tool in (generate, sign):
            if not tool.is_file() or not os.access(tool, os.X_OK):
                raise IntegrityError(f"missing pinned Sparkle signing tool: {tool.name}")
        account = ["--account", signing.account]
        key = runner.run([str(generate), *account, "-p"]).stdout.strip()
        if key != signing.public_key:
            raise IntegrityError(
                "the Sparkle Keychain account does not match the pinned public key"
            )
        signature = runner.run([str(sign), *account, "-p", str(dmg)]).stdout.strip()
        if not _valid_base64(signature, 64):
            raise IntegrityError("Sparkle did not return a valid EdDSA signature")
        runner.run([str(sign), *account, "--verify", str(dmg), signature])
        return signature
