from pathlib import Path

import pytest

from cartes import appbundle, branding
from cartes.errors import IntegrityError
from tests.branding_fixtures import write_source
from tests.fakes import FakeRunner


def fixture(tmp_path: Path) -> tuple[Path, branding.Identity]:
    identity = branding.load(write_source(tmp_path))
    dist = tmp_path / "distribution"
    for app in identity.applications:
        app_contents = dist / app.bundle_name / "Contents"
        (app_contents / "MacOS").mkdir(parents=True)
        (app_contents / "MacOS" / app.executable).write_bytes(b"macOS executable")
    for path in [appbundle.RENDERER, *appbundle.RENDERER_LIBRARIES, Path("libcdcwcs.dylib")]:
        (dist / path).parent.mkdir(parents=True, exist_ok=True)
        (dist / path).write_bytes(b"native library or tool")
    (dist / "data/constellation").mkdir()
    (dist / "data/constellation/boundary").write_bytes(b"catalog data")
    (dist / "LICENSES").mkdir()
    (dist / "NOTICES.txt").write_text("component notices")
    return dist, identity


@pytest.mark.parametrize(
    ("version", "expected"),
    [
        ("4.3-5065-c7", False),
        ("1.0.0-rc.9", False),
        ("1.0.0-rc.10", True),
        ("1.1.0-rc.1", True),
        ("1.0.1", True),
    ],
)
def test_standalone_layout_preserves_historical_candidates(version: str, expected: bool) -> None:
    assert appbundle.enabled(version) is expected


def test_relocates_resources_and_nested_code_to_standard_locations(tmp_path: Path) -> None:
    dist, identity = fixture(tmp_path)
    runner = FakeRunner().on("/usr/bin/install_name_tool")
    app = appbundle.embed(runner, dist, identity)
    assert list(dist.iterdir()) == [app]
    assert (app / "Contents/Resources/data/constellation/boundary").read_bytes() == b"catalog data"
    assert (app / "Contents/Resources/NOTICES.txt").read_text() == "component notices"
    assert (app / "Contents/Frameworks/libcdcwcs.dylib").is_file()
    assert (app / "Contents/Frameworks/libjpeg.9.dylib").is_file()
    assert (app / "Contents/Helpers/xplanet").is_file()
    for companion in identity.applications[1:]:
        assert (app / "Contents/Helpers" / companion.bundle_name).is_dir()
    assert runner.called("/usr/bin/install_name_tool")
    assert "@executable_path/../Frameworks" in runner.calls[0]


def test_incomplete_candidate_is_rejected_before_moving_assets(tmp_path: Path) -> None:
    dist, identity = fixture(tmp_path)
    (dist / appbundle.RENDERER_LIBRARIES[0]).unlink()
    runner = FakeRunner()
    with pytest.raises(IntegrityError, match="cannot embed"):
        appbundle.embed(runner, dist, identity)
    assert not runner.calls
    assert (dist / appbundle.RENDERER).is_file()


def test_standalone_image_installs_the_app_from_the_root(tmp_path: Path) -> None:
    from cartes import inventory, package

    dist, identity = fixture(tmp_path)
    identity = branding.Identity(
        {
            **identity.constants,
            "ProductVersion": "1.0.0-rc.10",
            "ProductUpstreamVersion": "4.3-5065",
        },
        identity.source_unit_sha256,
    )
    app = appbundle.embed(FakeRunner().on("/usr/bin/install_name_tool"), dist, identity)
    image = tmp_path / "candidate.dmg"

    def ditto(args: list[str]) -> tuple[int, str, str]:
        assert Path(args[1]) == app
        assert Path(args[2]).name == app.name
        Path(args[2]).mkdir()
        return 0, "", ""

    def disk(args: list[str]) -> tuple[int, str, str]:
        staging = Path(args[args.index("-srcfolder") + 1])
        assert set(p.name for p in staging.iterdir()) == {app.name, "Applications", "README.txt"}
        assert (
            f"Drag {app.name} onto the Applications link." in (staging / "README.txt").read_text()
        )
        assert (staging / "Applications").readlink() == Path("/Applications")
        assert [entry.path for entry in inventory.scan(staging, top_level=app.name)] == [app.name]
        image.write_bytes(b"mock image")
        return 0, "", ""

    runner = FakeRunner().on("/usr/bin/ditto", fn=ditto).on("/usr/bin/hdiutil", fn=disk)
    assert (
        package.create_dmg(
            runner, dist, image, "1.0.0-rc.10", "arm64", "source.tar.gz", identity=identity
        )
        == image
    )
