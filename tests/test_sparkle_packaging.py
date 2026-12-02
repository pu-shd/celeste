import base64
import io
import plistlib
import tarfile
from pathlib import Path

import pytest

from cartes import sparkle
from cartes.archives import extract_sparkle
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file
from tests.fakes import FakeRunner


def _archive(path: Path, *, link: str = "Versions/B/Sparkle", tool_is_link: bool = False) -> Path:
    with tarfile.open(path, "w:xz") as archive:
        for name, payload in (
            ("./LICENSE", b"Sparkle license"),
            ("./Sparkle.framework/Versions/B/Sparkle", b"framework binary"),
            ("./Sparkle Test App.app/Contents/test", b"upstream test app"),
            ("./bin/generate_keys", b"key tool"),
            ("./bin/sign_update", b"signing tool"),
            ("./bin/other", b"unrelated tool"),
        ):
            entry = tarfile.TarInfo(name)
            if name.endswith("/sign_update") and tool_is_link:
                entry.type = tarfile.SYMTYPE
                entry.linkname = "generate_keys"
                archive.addfile(entry)
                continue
            if name.startswith("./bin/"):
                entry.mode = 0o755
            entry.size = len(payload)
            archive.addfile(entry, io.BytesIO(payload))
        entry = tarfile.TarInfo("./Sparkle.framework/Sparkle")
        entry.type = tarfile.SYMTYPE
        entry.linkname = link
        archive.addfile(entry)
    return path


def test_extracts_framework_and_signing_tools_and_preserves_internal_links(tmp_path: Path) -> None:
    archive = _archive(tmp_path / "sparkle.tar.xz")
    destination = tmp_path / "sparkle-runtime"
    for _ in range(2):
        extract_sparkle(archive, destination, sha256_file(archive))
        assert {path.name for path in destination.iterdir()} == {
            "LICENSE",
            "Sparkle.framework",
            "bin",
        }
        assert {path.name for path in (destination / "bin").iterdir()} == {
            "generate_keys",
            "sign_update",
        }
        assert (destination / "Sparkle.framework/Sparkle").readlink() == Path("Versions/B/Sparkle")


@pytest.mark.parametrize("link", ["../../outside", "../LICENSE"])
def test_rejects_links_outside_the_framework_before_install(tmp_path: Path, link: str) -> None:
    archive = _archive(tmp_path / "sparkle.tar.xz", link=link)
    destination = tmp_path / "sparkle-runtime"
    with pytest.raises(IntegrityError, match="Sparkle"):
        extract_sparkle(archive, destination, sha256_file(archive))
    assert not destination.exists()


def test_signing_tools_cannot_be_symlinks(tmp_path: Path) -> None:
    archive = _archive(tmp_path / "sparkle.tar.xz", tool_is_link=True)
    with pytest.raises(IntegrityError, match="regular file"):
        extract_sparkle(archive, tmp_path / "sparkle-runtime", sha256_file(archive))


@pytest.mark.parametrize(
    ("version", "keyed", "feed"),
    [
        ("1.0.0-rc.12", False, "appcast-rc.xml"),
        ("1.0.0-rc.13", True, "appcast-rc.xml"),
        ("1.0.1", True, "appcast.xml"),
    ],
)
def test_install_configures_the_release_feed_and_keeps_updates_opt_in(
    repo_root: Path, tmp_path: Path, version: str, keyed: bool, feed: str
) -> None:
    archive = _archive(tmp_path / "sparkle.tar.xz")
    sources = tmp_path / "sources"
    extract_sparkle(archive, sources / "sparkle-runtime", sha256_file(archive))
    license_file = sources / "sparkle/LICENSE"
    license_file.parent.mkdir()
    license_file.write_bytes(b"Sparkle license")
    app = tmp_path / "Celeste.app"
    info = app / "Contents/Info.plist"
    info.parent.mkdir(parents=True)
    info.write_bytes(plistlib.dumps({"CFBundleShortVersionString": "1.0.0"}))
    sparkle.install(sources, app, version, repo_root)
    settings = plistlib.loads(info.read_bytes())
    assert settings["SUFeedURL"] == f"https://pu-shd.github.io/celeste/{feed}"
    assert settings["SUEnableAutomaticChecks"] is False
    assert settings["SUAllowsAutomaticUpdates"] is False
    assert (app / "Contents/Frameworks/Sparkle.framework/Sparkle").is_symlink()
    assert not (app / "Contents/bin").exists()
    if keyed:
        signing = sparkle.signing_settings(repo_root, version)
        assert signing is not None
        assert settings["SUPublicEDKey"] == signing.public_key
        assert settings["SUVerifyUpdateBeforeExtraction"] is True
    else:
        assert "SUPublicEDKey" not in settings
    assert sparkle.enabled("1.0.0-rc.11")
    assert not sparkle.enabled("1.0.0-rc.10")


@pytest.mark.parametrize("matching_key", [True, False])
def test_signing_requires_the_pinned_key_and_verifies_the_signature(
    repo_root: Path, tmp_path: Path, matching_key: bool
) -> None:
    archive = _archive(tmp_path / "sparkle.tar.xz")
    dmg = tmp_path / "update.dmg"
    dmg.write_bytes(b"test update")
    signing = sparkle.signing_settings(repo_root, "1.0.0-rc.13")
    assert signing is not None
    signature = base64.b64encode(b"a" * 64).decode()

    def stub(args: list[str]) -> tuple[int, str, str]:
        assert args[1:3] == ["--account", signing.account]
        if Path(args[0]).name == "generate_keys":
            assert args[3:] == ["-p"]
            return 0, signing.public_key if matching_key else "wrong key", ""
        if args[3] == "-p":
            assert args[4:] == [str(dmg)]
            return 0, signature, ""
        assert args[3:] == ["--verify", str(dmg), signature]
        return 0, "", ""

    runner = FakeRunner().on(fn=stub)
    if matching_key:
        assert sparkle.sign_update(runner, archive, sha256_file(archive), dmg, signing) == signature
        assert len(runner.called("--verify")) == 1
    else:
        with pytest.raises(IntegrityError, match="pinned public key"):
            sparkle.sign_update(runner, archive, sha256_file(archive), dmg, signing)
        assert len(runner.calls) == 1
