from __future__ import annotations

import json
from pathlib import Path

import pytest

from cartes import executor
from cartes.errors import IntegrityError
from cartes.xplanet import build_xplanet, check_metadata
from tests.fakes import FakeRunner


def test_native_planet_dependencies_require_arm64_macos11_and_system_zlib() -> None:
    check_metadata(
        "libpng16.16.dylib",
        "arm64",
        "minos 11.0",
        "@rpath/libpng16.16.dylib",
        ["/usr/lib/libz.1.dylib", "/usr/lib/libSystem.B.dylib"],
    )
    for arch, minimum, identity, libs in [
        ("arm64", "minos 15.0", "@rpath/libpng16.16.dylib", ["/usr/lib/libz.1.dylib"]),
        ("arm64", "minos 11.0", "/opt/local/lib/libpng16.16.dylib", ["/usr/lib/libz.1.dylib"]),
        ("arm64", "minos 11.0", "@rpath/libpng16.16.dylib", ["@rpath/libz.1.dylib"]),
        ("arm64", "minos 11.0", "@rpath/libpng16.16.dylib", ["/usr/lib/libSystem.B.dylib"]),
    ]:
        with pytest.raises(IntegrityError):
            check_metadata("libpng16.16.dylib", arch, minimum, identity, libs)


def test_planet_sources_build_and_render_only_in_the_isolated_executor(tmp_path: Path) -> None:
    runner = FakeRunner().on("sudo")
    runner.on("/usr/bin/lipo", "-archs", out="arm64\n")
    runner.on("/usr/bin/vtool", "-show-build", out="minos 11.0\n")
    runner.on(
        "/usr/bin/otool", "-D", fn=lambda a: (0, a[-1] + ":\n@rpath/" + Path(a[-1]).name + "\n", "")
    )

    def linked(a: list[str]) -> tuple[int, str, str]:
        name = Path(a[-1]).name
        libs = (["@rpath/" + name] if name.endswith(".dylib") else []) + [
            "/usr/lib/libSystem.B.dylib"
        ]
        if name == "libpng16.16.dylib":
            libs.append("/usr/lib/libz.1.dylib")
        if name == "xplanet":
            libs.extend(["@rpath/libjpeg.9.dylib", "@rpath/libpng16.16.dylib"])
        return (
            0,
            a[-1]
            + ":\n"
            + "".join(
                " " + n + " (compatibility version 1.0.0, current version 1.0.0)\n" for n in libs
            ),
            "",
        )

    runner.on("/usr/bin/otool", "-L", fn=linked)

    def image(a: list[str]) -> tuple[int, str, str]:
        return (
            0,
            "NATIVE_RENDER "
            + json.dumps(
                {
                    "image": Path(a[-1]).name,
                    "width": 128,
                    "height": 128,
                    "colours": 250,
                    "sha256": "a" * 64,
                }
            )
            + "\n",
            "",
        )

    runner.on("/usr/bin/python3", "-c", fn=image)
    build_xplanet(
        runner,
        executor.BuildUserExecutor("_cartesbuild", Path("/b/home")),
        Path("/b/src"),
        Path("/b/native/xplanet"),
        Path("/b/stage/native-tests"),
        {"MACOSX_DEPLOYMENT_TARGET": "11.0"},
        tmp_path / "build.log",
    )
    assert all(a[:5] == ["sudo", "-n", "-u", "_cartesbuild", "-H"] for a in runner.calls)
    assert len(runner.called("/usr/bin/make", "check")) == 2
    preparations = [
        a
        for a in runner.calls
        if a[-1] == "/b/src/native-sources/jpeg/jpeg-9f" and "/usr/bin/python3" in a
    ]
    assert len(preparations) == 1
    assert "libjpeg.exports" in preparations[0][-2]
    first_jpeg_configure = next(i for i, a in enumerate(runner.calls) if "./configure" in a)
    assert runner.calls.index(preparations[0]) < first_jpeg_configure
    copies = [
        a for a in runner.calls if "/bin/cp" in a and a[-1].endswith(("config.guess", "config.sub"))
    ]
    assert len(copies) == 2
    assert all("/autoconf-2.72/build-aux/" in a[-2] for a in copies)
    first_configure = next(i for i, a in enumerate(runner.calls) if "--with-x=no" in a)
    assert all(runner.calls.index(a) < first_configure for a in copies)
    modes = [a for a in runner.calls if "/bin/chmod" in a]
    assert len(modes) == 1
    assert modes[0][-6:] == [
        "0755",
        "/b/src/native-sources/xplanet/xplanet-r224/install-sh",
        "/b/src/native-sources/xplanet/xplanet-r224/missing",
        "/b/src/native-sources/xplanet/xplanet-r224/depcomp",
        "/b/src/native-sources/xplanet/xplanet-r224/config.guess",
        "/b/src/native-sources/xplanet/xplanet-r224/config.sub",
    ]
    assert runner.calls.index(modes[0]) < first_configure

    assert len(runner.called("/usr/bin/lipo", "-archs")) == 3
    assert len(runner.called("/usr/bin/sips", "-s", "format", "bmp")) == 37
    assert len(runner.called("/usr/bin/sips", "--resampleHeightWidth")) == 2
    assert not runner.called("/usr/bin/install_name_tool")
    assert not runner.called("-map")
    configs = runner.called("-config")
    assert len(configs) == 35
    for command in configs:
        preview_path = command[command.index("-output") + 1]
        if Path(preview_path).name.startswith("texture-"):
            assert command[command.index("-localtime") + 1] == "12"
            assert "-longitude" not in command
        else:
            assert command[command.index("-longitude") + 1] == "0"
            assert "-localtime" not in command
    assert {a[a.index("-body") + 1] for a in configs} >= {
        "earth",
        "moon",
        "jupiter",
        "ariel",
        "hyperion",
        "pluto",
        "charon",
        "sun",
    }
    writes = [a for a in runner.calls if a[-1].startswith("[") and "\nmap=" in a[-1]]
    assert len(writes) == 35
    assert all("\nmap=/b/src/tools/data/" in a[-1] for a in writes)
    assert any("-lz" in a for a in runner.calls)
    assert any(
        "-dynamiclib" in a and "-Wl,-install_name,@rpath/libjpeg.9.dylib" in a for a in runner.calls
    )
    assert any("-Wl,-rpath,@executable_path" in arg for a in runner.calls for arg in a)


@pytest.mark.parametrize("corrupt", [False, True])
def test_application_install_uses_and_rechecks_all_source_built_renderer_bytes(
    tmp_path: Path, repo_root: Path, monkeypatch: pytest.MonkeyPatch, corrupt: bool
) -> None:
    from cartes import build, locks, native, xplanet
    from tests.test_build_boundary import EX, _tc, _tc_lock

    paths = build.build_paths(tmp_path / "build", "4.3-5054-c1", "arm64")
    calls: list[Path] = []

    def renderer(*args: object) -> Path:
        calls.append(Path(str(args[2])))
        return Path("/source-built/renderer")

    monkeypatch.setattr(native, "build_openssl", lambda *args: Path("/source-built/ssl"))
    monkeypatch.setattr(xplanet, "source_inputs", lambda _: True)
    monkeypatch.setattr(xplanet, "build_xplanet", renderer)

    def make(argv: list[str]) -> tuple[int, str, str]:
        if "install" in argv:
            (paths.prefix / "skychart.app").mkdir(parents=True, exist_ok=True)
        return 0, "", ""

    runner = FakeRunner().on("sudo", fn=make).on("/bin/cat", out="const RevisionStr = '';\n")
    runner.on(
        "/usr/bin/shasum",
        "-a",
        "256",
        fn=lambda a: (
            0,
            ("b" if corrupt and "/data/planet/" in a[-1] else "a") * 64 + "  library\n",
            "",
        ),
    )

    def run() -> None:
        build.build_skychart(
            runner,
            EX,
            paths,
            locks.load_upstream(repo_root),
            _tc_lock(repo_root),
            tmp_path / "input.tar",
            tmp_path / "laz",
            _tc(),
            tmp_path / "build.log",
        )

    if corrupt:
        with pytest.raises(IntegrityError, match="installed renderer differs"):
            run()
    else:
        run()
        assert calls == [paths.src]
        commands = [" ".join(a) for a in runner.calls if "/usr/bin/make" in a]
        assert commands and all(
            "NAVCELESTE_XPLANET_LIBDIR=/source-built/renderer" in a for a in commands
        )
        assert (
            len([a for a in runner.calls if "/usr/bin/shasum" in a and "/data/planet/" in a[-1]])
            == 3
        )


def test_renderer_and_both_image_library_maps_are_mandatory() -> None:
    from cartes.linkmap import REQUIRED

    assert {"xplanet.map", "libjpeg.9.dylib.map", "libpng16.16.dylib.map"} <= set(REQUIRED)


def test_production_renderer_inputs_are_pinned_and_remove_every_unresolved_binary(
    repo_root: Path,
) -> None:
    from cartes import locks, xplanet

    lock = locks.load_upstream(repo_root)
    assert xplanet.source_inputs(lock) is True
    inputs = {a.name: a for a in lock.archives}
    assert (
        inputs["xplanet"].sha256
        == "61ed184b9392a56e4c66d8ab7e852d49368d0aab4bf98c815be954ce411f4701"
    )
    assert (
        inputs["jpeg"].sha256 == "04705c110cb2469caa79fb71fba3d7bf834914706e9641a4589485c1f832565b"
    )
    assert (
        inputs["libpng"].sha256
        == "86a3e4b501f7f50e392c4e456ea158893e9a595b1c63eb88c7bb9f6cf8772dad"
    )
    assert (
        inputs["autoconf-aux"].sha256
        == "ba885c1319578d6c94d46e9b0dceb4014caafe2490e437a0dbca3f270a223f5a"
    )
    assert not lock.vendored
    assert "UNRESOLVED" not in (repo_root / "upstream.lock.json").read_text()
