from __future__ import annotations

from dataclasses import replace
from pathlib import Path

import pytest

from cartes import locks, native, vm
from cartes.errors import IntegrityError


def test_production_openssl_is_a_pinned_supported_source_not_a_vendored_binary(
    repo_root: Path,
) -> None:
    lock = locks.load_upstream(repo_root)
    source = native.openssl_source(lock)
    assert source is not None
    assert source.version == "3.5.9"
    assert source.sha256 == "603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a"
    assert not any("openssl-mac" in item.path for item in lock.vendored)


def test_source_and_prebuilt_openssl_cannot_silently_coexist(repo_root: Path) -> None:
    lock = locks.load_upstream(repo_root)
    source = locks.Archive(
        "openssl",
        "https://example.test/openssl.tar.gz",
        "3.5.9",
        "a" * 64,
        "skychart/native-sources/openssl",
    )
    prebuilt = locks.VendoredBinary(
        "skychart", "system_integration/MacOSX/data/openssl-mac-arm64.tgz", "b" * 64, "arm64"
    )
    with pytest.raises(IntegrityError, match="both source and prebuilt"):
        native.openssl_source(replace(lock, archives=(source,), vendored=(prebuilt,)))


def test_native_recipe_revision_invalidates_golden(repo_root: Path) -> None:
    tc = locks.load_toolchain(repo_root).for_arch("arm64")
    assert tc.vm is not None
    changed = replace(tc, native_build_revision="openssl-3.5.9-recipe2")
    assert vm.golden_key(tc.vm, tc, b"script") != vm.golden_key(tc.vm, changed, b"script")


def test_dylib_gate_requires_arm64_macos11_and_relocatable_dependencies() -> None:
    native.check_dylib_metadata(
        "arm64",
        "minos 11.0",
        "@rpath/libssl.3.dylib",
        ["@rpath/libcrypto.3.dylib", "/usr/lib/libSystem.B.dylib"],
    )
    for arch, minimum, identity, libraries in [
        ("x86_64", "minos 11.0", "@rpath/libssl.3.dylib", []),
        ("arm64", "minos 15.0", "@rpath/libssl.3.dylib", []),
        ("arm64", "missing", "@rpath/libssl.3.dylib", []),
        ("arm64", "minos 11.0", "/opt/homebrew/lib/libssl.3.dylib", []),
        ("arm64", "minos 11.0", "@rpath/libssl.3.dylib", ["/opt/homebrew/lib/libcrypto.3.dylib"]),
    ]:
        with pytest.raises(IntegrityError):
            native.check_dylib_metadata(arch, minimum, identity, libraries)


def test_openssl_build_executes_only_through_isolated_executor_and_records_maps(
    tmp_path: Path,
) -> None:
    from cartes import executor
    from tests.fakes import FakeRunner

    ex = executor.BuildUserExecutor("_cartesbuild", Path("/b/home"))
    runner = FakeRunner().on("sudo")
    runner.on("/usr/bin/lipo", "-archs", out="arm64\n")
    runner.on("/usr/bin/vtool", "-show-build", out="minos 11.0\n")
    runner.on(
        "/usr/bin/otool", "-D", fn=lambda a: (0, a[-1] + ":\n@rpath/" + Path(a[-1]).name + "\n", "")
    )
    runner.on(
        "/usr/bin/otool",
        "-L",
        fn=lambda a: (
            0,
            a[-1]
            + ":\n @rpath/"
            + Path(a[-1]).name
            + " (compatibility version 3.0.0, current version 3.0.0)\n"
            " /usr/lib/libSystem.B.dylib "
            "(compatibility version 1.0.0, current version 1345.0.0)\n",
            "",
        ),
    )
    native.build_openssl(
        runner,
        ex,
        Path("/b/src/native-sources/openssl/openssl-3.5.9"),
        Path("/b/native/openssl"),
        {"PATH": "/usr/bin:/bin", "MACOSX_DEPLOYMENT_TARGET": "11.0"},
        tmp_path / "build.log",
    )
    assert all(call[:5] == ["sudo", "-n", "-u", "_cartesbuild", "-H"] for call in runner.calls)
    assert runner.called("/usr/bin/perl", "./Configure", "darwin64-arm64-cc", "shared")
    assert runner.called("/usr/bin/make", "test")
    assert any(
        "LIB_LDFLAGS=-dynamiclib $(CNF_LDFLAGS) $(LDFLAGS) -Wl,-map,$@.map" in call
        for call in runner.calls
    )
    assert not any("LDFLAGS=-Wl,-map,$@.map" in call for call in runner.calls)
    assert not runner.called("/usr/bin/install_name_tool")
    assert any("libdir=@rpath" in call for call in runner.calls)
    assert len(runner.called("/bin/test", "-s")) == 2
    assert not any("CARTES_SIGN" in str(call) for call in runner.calls)


def test_openssl_self_test_failure_stops_before_install(tmp_path: Path) -> None:
    from cartes import executor
    from cartes.errors import CommandError
    from tests.fakes import FakeRunner

    runner = (
        FakeRunner().on("sudo").on("/usr/bin/make", "test", rc=2, err="failed OpenSSL self test")
    )
    with pytest.raises(CommandError):
        native.build_openssl(
            runner,
            executor.BuildUserExecutor("_cartesbuild", Path("/b/home")),
            Path("/b/src"),
            Path("/b/native"),
            {"MACOSX_DEPLOYMENT_TARGET": "11.0"},
            tmp_path / "build.log",
        )
    assert not runner.called("/usr/bin/make", "install_sw")
    assert not runner.called("/usr/bin/install_name_tool")


def test_pinned_original_tarball_is_preserved_for_corresponding_source(tmp_path: Path) -> None:
    import hashlib

    from cartes import fetch

    data = b"pinned source archive bytes"
    digest = hashlib.sha256(data).hexdigest()
    archive = locks.Archive(
        "openssl",
        "https://example.test/openssl-3.5.9.tar.gz",
        "3.5.9",
        digest,
        "skychart/native-sources/openssl",
    )
    cache = tmp_path / "cache"
    cache.mkdir()
    source = cache / f"openssl-3.5.9-{digest[:12]}"
    source.write_bytes(data)
    snapshots = fetch.archive_source_snapshots((archive,), cache, tmp_path / "snapshots")
    assert snapshots["openssl"].name == "openssl-3.5.9.tar.gz"
    assert snapshots["openssl"].read_bytes() == data
    source.write_bytes(b"changed cache")
    with pytest.raises(IntegrityError, match="source archive hash"):
        fetch.archive_source_snapshots((archive,), cache, tmp_path / "other-snapshots")


def test_application_build_receives_the_source_built_library_directory(
    tmp_path: Path, repo_root: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    from cartes import build
    from tests.fakes import FakeRunner
    from tests.test_build_boundary import EX, _tc, _tc_lock

    paths = build.build_paths(tmp_path / "build", "4.3-5054-c1", "arm64")
    called: list[Path] = []

    def library(*args: object) -> Path:
        called.append(Path(str(args[2])))
        return Path("/source-built/lib")

    monkeypatch.setattr(native, "build_openssl", library)
    from cartes import xplanet

    monkeypatch.setattr(xplanet, "build_xplanet", lambda *args: Path("/source-built/renderer"))

    def make(argv: list[str]) -> tuple[int, str, str]:
        if "install" in argv:
            (paths.prefix / "skychart.app").mkdir(parents=True, exist_ok=True)
        return 0, "", ""

    runner = (
        FakeRunner()
        .on("sudo", fn=make)
        .on("/bin/cat", out="const RevisionStr = '';\n")
        .on("/usr/bin/shasum", "-a", "256", out="c" * 64 + "  library\n")
    )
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
    assert called and called[0].name == "openssl-3.5.9"
    commands = [" ".join(call) for call in runner.calls if "/usr/bin/make" in call]
    assert commands and all(
        "NAVCELESTE_OPENSSL_LIBDIR=/source-built/lib" in command for command in commands
    )


def test_install_cannot_fall_back_to_different_prebuilt_openssl(
    tmp_path: Path, repo_root: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    from cartes import build
    from tests.fakes import FakeRunner
    from tests.test_build_boundary import EX, _tc, _tc_lock

    paths = build.build_paths(tmp_path / "build", "4.3-5054-c1", "arm64")
    monkeypatch.setattr(native, "build_openssl", lambda *args: Path("/source-built/lib"))
    from cartes import xplanet

    monkeypatch.setattr(xplanet, "build_xplanet", lambda *args: Path("/source-built/renderer"))

    def make(argv: list[str]) -> tuple[int, str, str]:
        if "install" in argv:
            (paths.prefix / "skychart.app").mkdir(parents=True, exist_ok=True)
        return 0, "", ""

    runner = FakeRunner().on("sudo", fn=make).on("/bin/cat", out="const RevisionStr = '';\n")
    runner.on(
        "/usr/bin/shasum",
        "-a",
        "256",
        fn=lambda a: (0, ("b" if "skychart.app" in a[-1] else "a") * 64 + "  library\n", ""),
    )
    with pytest.raises(IntegrityError, match="installed OpenSSL differs"):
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


def test_native_library_maps_are_required_not_just_pascal_maps() -> None:
    from cartes import linkmap

    assert {
        "libcdcwcs.dylib.map",
        "libchealpix.dylib.map",
        "libcalceph.dylib.map",
        "libcrypto.3.dylib.map",
        "libssl.3.dylib.map",
    } <= set(linkmap.REQUIRED)


@pytest.mark.parametrize(
    "missing",
    [
        "libcdcwcs.dylib.map",
        "libchealpix.dylib.map",
        "libcalceph.dylib.map",
        "libcrypto.3.dylib.map",
        "libssl.3.dylib.map",
        "libjpeg.9.dylib.map",
        "libpng16.16.dylib.map",
        "xplanet.map",
    ],
)
def test_any_missing_native_library_map_fails_closed(tmp_path: Path, missing: str) -> None:
    from cartes import linkmap
    from tests.test_linkmap import map_text

    maps = tmp_path / "maps"
    maps.mkdir()
    bundle = tmp_path / "bundle"
    bundle.mkdir()
    for name in linkmap.REQUIRED:
        if name != missing:
            (maps / name).write_text(map_text())
    result = linkmap.check(maps, bundle)
    assert result["result"] == "fail"
    assert any(missing in error for error in result["errors"])
