import io
import plistlib
import tarfile
from pathlib import Path

import pytest

from cartes import sparkle
from cartes.archives import extract_sparkle
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file


def _archive(path: Path, *, link: str = "Versions/B/Sparkle") -> Path:
    with tarfile.open(path, "w:xz") as archive:
        for name, payload in (
            ("./LICENSE", b"Sparkle license"),
            ("./Sparkle.framework/Versions/B/Sparkle", b"framework binary"),
            ("./Sparkle Test App.app/Contents/test", b"upstream test app"),
        ):
            entry = tarfile.TarInfo(name)
            entry.size = len(payload)
            archive.addfile(entry, io.BytesIO(payload))
        entry = tarfile.TarInfo("./Sparkle.framework/Sparkle")
        entry.type = tarfile.SYMTYPE
        entry.linkname = link
        archive.addfile(entry)
    return path


def test_extracts_only_the_pinned_framework_and_preserves_internal_links(tmp_path: Path) -> None:
    archive = _archive(tmp_path / "sparkle.tar.xz")
    destination = tmp_path / "sparkle-runtime"
    for _ in range(2):
        extract_sparkle(archive, destination, sha256_file(archive))
        assert {path.name for path in destination.iterdir()} == {"LICENSE", "Sparkle.framework"}
        assert (destination / "Sparkle.framework/Sparkle").readlink() == Path("Versions/B/Sparkle")


@pytest.mark.parametrize("link", ["../../outside", "../LICENSE"])
def test_rejects_links_outside_the_framework_before_install(tmp_path: Path, link: str) -> None:
    archive = _archive(tmp_path / "sparkle.tar.xz", link=link)
    destination = tmp_path / "sparkle-runtime"
    with pytest.raises(IntegrityError, match="Sparkle"):
        extract_sparkle(archive, destination, sha256_file(archive))
    assert not destination.exists()


def test_install_configures_the_rc_feed_and_keeps_updates_opt_in(tmp_path: Path) -> None:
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
    sparkle.install(sources, app, "1.0.0-rc.11")
    settings = plistlib.loads(info.read_bytes())
    assert settings["SUFeedURL"] == "https://pu-shd.github.io/celeste/appcast-rc.xml"
    assert settings["SUEnableAutomaticChecks"] is False
    assert settings["SUAllowsAutomaticUpdates"] is False
    assert (app / "Contents/Frameworks/Sparkle.framework/Sparkle").is_symlink()
    assert sparkle.enabled("1.0.0-rc.11")
    assert not sparkle.enabled("1.0.0-rc.10")
