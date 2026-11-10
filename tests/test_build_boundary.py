from __future__ import annotations

import plistlib
from pathlib import Path
from typing import Any

import pytest

from cartes import boundary, build, executor, locks
from cartes.errors import CartesError, CommandError, ConfigError, IntegrityError
from cartes.toolchain import TOOL_PATH, Toolchain, check_supported, detect
from tests.fakes import FakeRunner

USER = "_cartesbuild"
EX = executor.BuildUserExecutor(USER, Path("/b/home"))


def _native_metadata(runner: FakeRunner) -> FakeRunner:
    runner.on("/bin/cat", fn=lambda a: (0, "const RevisionStr = '';\n", ""))
    runner.on("/usr/bin/lipo", "-archs", out="arm64\n")
    runner.on("/usr/bin/vtool", "-show-build", out="minos 11.0\n")
    runner.on(
        "/usr/bin/otool", "-D", fn=lambda a: (0, a[-1] + ":\n@rpath/" + Path(a[-1]).name + "\n", "")
    )
    from tests.native_fixtures import linked, render_output

    runner.on("/usr/bin/otool", "-L", fn=lambda a: (0, linked(a[-1]), ""))
    runner.on("/usr/bin/python3", "-c", fn=render_output)
    runner.on("/usr/bin/shasum", "-a", "256", out="c" * 64 + "  library\n")
    return runner


def _tc() -> Toolchain:
    return Toolchain(
        "arm64",
        "27.0",
        "xcode",
        "27.2",
        "27.2",
        "/sdk",
        "3.2.3",
        "/usr/local/bin/fpc",
        "f" * 64,
        "/usr/local/lib/fpc/3.2.3",
    )


def _tc_lock(repo_root: Path) -> locks.ToolchainArch:
    return locks.load_toolchain(repo_root).for_arch("arm64")


def test_unsupported_toolchain_rejected(repo_root: Path) -> None:
    lock = _tc_lock(repo_root)
    check_supported(_tc(), lock)
    bad = Toolchain(**{**_tc().as_dict(), "fpc": "3.3.1", "developer_tools": "26.5"})
    with pytest.raises(IntegrityError, match=r"fpc 3\.3\.1.*Xcode 26\.5"):
        check_supported(bad, lock)
    clt = Toolchain(
        **{
            **_tc().as_dict(),
            "developer_tools_kind": "command_line_tools",
            "developer_tools": "27.2.0.0.1.1761000000",
        }
    )
    check_supported(clt, lock)
    only_xcode = locks.ToolchainArch(**{**lock.__dict__, "developer_tools": {"xcode": ("27.2",)}})
    with pytest.raises(IntegrityError, match=r"Command Line Tools 27\.2\.0.*supported none"):
        check_supported(clt, only_xcode)


def test_every_build_command_runs_as_build_user(tmp_path: Path, repo_root: Path) -> None:
    paths = build.build_paths(tmp_path / "b", "4.3-5054-c1", "arm64")

    def make(argv: list[str]) -> tuple[int, str, str]:
        if "install" in argv:
            (paths.prefix / "skychart.app").mkdir(parents=True, exist_ok=True)
        return 0, "", ""

    r = FakeRunner().on("sudo", fn=make)
    up = locks.load_upstream(repo_root)
    build.build_skychart(
        _native_metadata(r),
        EX,
        paths,
        up,
        _tc_lock(repo_root),
        tmp_path / "in.tar",
        tmp_path / "laz",
        _tc(),
        tmp_path / "log",
    )
    assert r.calls and all(c[:5] == ["sudo", "-n", "-u", USER, "-H"] for c in r.calls)
    assert all("/usr/bin/env" in c and "-i" in c for c in r.calls)
    joined = [" ".join(c) for c in r.calls]
    assert not any("install_nonfree" in j for j in joined)
    assert any("fpcopts=-CX -XX -Xs -Cs8388608 -Xm" in j for j in joined)
    assert any("/usr/bin/python3 -m venv --without-pip .venv" in j for j in joined)
    assert any(
        c[-3:] == ["/bin/cp", str(paths.src / "skychart/catgen"), str(paths.prefix / "catgen")]
        for c in r.calls
    )
    for env_line in joined:
        assert "CARTES_SIGN" not in env_line and "GH_TOKEN" not in env_line


def test_compiler_failure_propagates(tmp_path: Path, repo_root: Path) -> None:
    paths = build.build_paths(tmp_path / "b", "4.3-5054-c1", "arm64")

    def make(argv: list[str]) -> tuple[int, str, str]:
        if argv[-2:] == ["/usr/bin/make", "CPU_TARGET=aarch64"]:  # the compile step
            return 2, "", "Fatal: Compilation aborted"
        return 0, "", ""

    r = FakeRunner().on("sudo", fn=make)
    with pytest.raises(CommandError):
        build.build_skychart(
            _native_metadata(r),
            EX,
            paths,
            locks.load_upstream(repo_root),
            _tc_lock(repo_root),
            tmp_path / "in.tar",
            tmp_path / "laz",
            _tc(),
            tmp_path / "log",
        )
    assert r.calls[-1][-2:] == ["/usr/bin/make", "CPU_TARGET=aarch64"]
    assert not any("install" in c for c in r.calls)


def test_build_without_app_fails(tmp_path: Path, repo_root: Path) -> None:
    paths = build.build_paths(tmp_path / "b", "4.3-5054-c1", "arm64")
    no_app = FakeRunner().on("sudo").on("/bin/test", "-d", rc=1)
    with pytest.raises(CartesError, match="was not produced"):
        build.build_skychart(
            _native_metadata(no_app),
            EX,
            paths,
            locks.load_upstream(repo_root),
            _tc_lock(repo_root),
            tmp_path / "in.tar",
            tmp_path / "laz",
            _tc(),
            tmp_path / "log",
        )


def test_lazarus_reused_only_for_same_inputs(tmp_path: Path, repo_root: Path) -> None:
    paths = build.build_paths(tmp_path / "b", "4.3-5054-c1", "arm64")
    lock = _tc_lock(repo_root)
    lazdir = paths.lazarus(lock.lazarus_commit)
    marker = build.lazarus_marker(lock, _tc()) + "\n"
    r = FakeRunner().on("sudo", fn=lambda a: (1, "", "unexpected")).on("/bin/cat", out=marker)
    assert build.build_lazarus(r, EX, lazdir, lock, tmp_path / "s", _tc(), tmp_path / "l") == lazdir
    assert len(r.calls) == 1 and r.calls[0][-1] == str(lazdir / ".cartes-built")
    other = Toolchain(**{**_tc().as_dict(), "fpc_sha256": "e" * 64})
    r2 = FakeRunner().on("sudo").on("/bin/cat", out=marker)
    build.build_lazarus(r2, EX, lazdir, lock, tmp_path / "s", other, tmp_path / "l")
    assert r2.called("lazbuild")
    assert all(c[:5] == ["sudo", "-n", "-u", USER, "-H"] for c in r2.calls)
    missing = FakeRunner().on("sudo").on("/bin/cat", rc=1, err="No such file")
    build.build_lazarus(missing, EX, lazdir, lock, tmp_path / "s", _tc(), tmp_path / "l")
    assert missing.called("lazbuild")


def test_build_puts_compiler_tools_first_on_path(tmp_path: Path, repo_root: Path) -> None:
    # fpcres, fpcmake etc. live beside fpc; makefiles find them through PATH
    paths = build.build_paths(tmp_path / "b", "4.3-5054-c1", "arm64")
    r = FakeRunner().on("sudo")
    build.build_skychart(
        _native_metadata(r),
        EX,
        paths,
        locks.load_upstream(repo_root),
        _tc_lock(repo_root),
        tmp_path / "in.tar",
        tmp_path / "laz",
        _tc(),
        tmp_path / "log",
    )
    make = [c for c in r.calls if "/usr/bin/make" in c]
    assert make and all("PATH=/usr/local/bin:" + TOOL_PATH in c for c in make)
    r2 = FakeRunner().on("sudo").on("/bin/cat", rc=1, err="No such file")
    build.build_lazarus(
        r2, EX, tmp_path / "laz", _tc_lock(repo_root), tmp_path / "s", _tc(), tmp_path / "l"
    )
    laz_make = next(c for c in r2.calls if "/usr/bin/make" in c)
    assert "PATH=/usr/local/bin:" + TOOL_PATH in laz_make


def test_install_prefix_has_no_spaces(tmp_path: Path) -> None:
    # upstream install_darwin.sh uses $destdir unquoted
    paths = build.build_paths(tmp_path / "b", "4.3-5054-c1", "arm64")
    assert " " not in paths.prefix.name and paths.prefix.name == "skychart"


def test_lazarus_builds_what_skychart_links_against(tmp_path: Path, repo_root: Path) -> None:
    lock = _tc_lock(repo_root)
    lazdir = tmp_path / "laz"
    r = FakeRunner().on("sudo").on("/bin/cat", rc=1, err="No such file")
    build.build_lazarus(r, EX, lazdir, lock, tmp_path / "s", _tc(), tmp_path / "l")
    make = next(c for c in r.calls if "/usr/bin/make" in c)
    for target in ("lazbuild", "lcl", "basecomponents", "bigidecomponents", "tools"):
        assert target in make
    assert "LCL_PLATFORM=cocoa" in make
    probed = {c[-1] for c in r.calls if "/bin/test" in c and "-e" in c}
    assert str(lazdir / "lcl/units/aarch64-darwin/cocoa/interfaces.ppu") in probed
    assert str(lazdir / "tools/svn2revisioninc") in probed


def test_lazarus_build_missing_units_fails(tmp_path: Path, repo_root: Path) -> None:
    lock = _tc_lock(repo_root)
    lazdir = tmp_path / "laz"
    missing = str(lazdir / "components/printers/lib/aarch64-darwin/cocoa")
    r = (
        FakeRunner()
        .on("sudo")
        .on("/bin/cat", rc=1, err="No such file")
        .on("/bin/test", "-e", missing, rc=1)
    )
    with pytest.raises(IntegrityError, match="printers"):
        build.build_lazarus(r, EX, lazdir, lock, tmp_path / "s", _tc(), tmp_path / "l")
    assert not r.called(".cartes-built")


def _detect_runner(
    devdir_units: bool = True, cpu: str = "aarch64", devdir: str = "/Applications/Xcode.app"
) -> FakeRunner:
    fpc = "/opt/homebrew/Cellar/fpc/3.2.2/bin/fpc"
    return (
        FakeRunner()
        .on("/usr/bin/env", fn=lambda a: (1, "", f"unexpected {a}"))
        .on("sw_vers", out="27.2\n")
        .on("xcode-select", "-p", out=devdir + "\n")
        .on("xcodebuild", out="Xcode 27.2\nBuild version 27C1\n")
        .on(
            "pkgutil",
            out="package-id: com.apple.pkg.CLTools_Executables\nversion: 27.2.0.0.1.1761\n",
        )
        .on("--show-sdk-version", out="27.2\n")
        .on("--show-sdk-path", out="/sdk\n")
        .on("/usr/bin/which", "fpc", out="/opt/homebrew/bin/fpc\n")
        .on("/bin/realpath", out=fpc + "\n")
        .on(fpc, "-iV", out="3.2.2\n")
        .on(fpc, "-Paarch64", "-iTP", out=cpu + "\n")
        .on("/bin/test", "-d", rc=0 if devdir_units else 1)
        .on("/usr/bin/shasum", out=f"{'a' * 64}  {fpc}\n")
    )


def test_detect_runs_every_probe_through_the_executor() -> None:
    r = _detect_runner()
    tc = detect(r, executor.LocalExecutor(Path("/Users/op")), "arm64")
    assert (tc.developer_tools_kind, tc.developer_tools) == ("xcode", "27.2")
    assert (tc.macos, tc.fpc, tc.fpc_sha256) == ("27.2", "3.2.2", "a" * 64)
    assert tc.fpcdir == "/opt/homebrew/Cellar/fpc/3.2.2/lib/fpc/3.2.2"
    assert r.calls and all(c[:2] == ["/usr/bin/env", "-i"] for c in r.calls)
    assert all("GH_TOKEN" not in " ".join(c) for c in r.calls)


@pytest.mark.parametrize(
    "kwargs,message",
    [({"devdir_units": False}, "units for aarch64-darwin"), ({"cpu": "x86_64"}, "cannot target")],
)
def test_detect_rejects_incomplete_fpc(kwargs: dict[str, Any], message: str) -> None:
    with pytest.raises(ConfigError, match=message):
        detect(_detect_runner(**kwargs), executor.LocalExecutor(Path("/h")), "arm64")


def test_detect_recognizes_command_line_tools() -> None:
    r = _detect_runner(devdir="/Library/Developer/CommandLineTools/")
    tc = detect(r, executor.LocalExecutor(Path("/h")), "arm64")
    assert (tc.developer_tools_kind, tc.developer_tools) == (
        "command_line_tools",
        "27.2.0.0.1.1761",
    )
    assert not r.called("xcodebuild")


def test_sha256_helper_rejects_unparsed_output() -> None:
    r = FakeRunner().on("/usr/bin/shasum", out="garbage")
    with pytest.raises(IntegrityError, match="cannot parse shasum"):
        executor.sha256(r, executor.LocalExecutor(Path("/h")), Path("/x"))


def test_candidate_transfer_and_versions(tmp_path: Path) -> None:
    staged = tmp_path / "stage"
    (staged / "skychart.app" / "Contents").mkdir(parents=True)
    with (staged / "skychart.app" / "Contents" / "Info.plist").open("wb") as fh:
        plistlib.dump({"CFBundleShortVersionString": "1.0"}, fh)
    (staged / "lib.dylib").write_bytes(b"x")
    (staged / "lib.dylib").chmod(0o777)
    cand = build.transfer_candidate(staged, tmp_path / "sign" / "Cartes du Ciel")
    assert (cand / "lib.dylib").stat().st_mode & 0o022 == 0
    build.set_bundle_versions(cand, "4.3-5054")
    with (cand / "skychart.app" / "Contents" / "Info.plist").open("rb") as fh:
        info = plistlib.load(fh)
    assert (info["CFBundleShortVersionString"], info["CFBundleVersion"]) == ("4.3", "5054")


# ------------------------------------------------------------------ boundary

HOME = Path("/Users/operator")


def _boundary_runner(
    admin: bool = False,
    identities: str = "0",
    readable: bool = False,
    sudo_ok: bool = True,
    user_sudo: bool = False,
) -> FakeRunner:
    def ls(argv: list[str]) -> tuple[int, str, str]:
        return (0, "x", "") if readable else (1, "", f"ls: {argv[-1]}: Permission denied")

    return (
        FakeRunner()
        .on("sudo", "-n", "-u", USER, fn=lambda a: (1, "", "unexpected"))
        .on(
            "/usr/bin/id",
            rc=0 if sudo_ok else 1,
            out=USER if sudo_ok else "",
            err="" if sudo_ok else "sudo: a password is required",
        )
        .on(
            "/usr/sbin/dseditgroup",
            rc=0 if admin else 67,
            out="yes _cartesbuild is a member of admin\n" if admin else "",
        )
        .on("/usr/bin/sudo", "-n", "-l", rc=0 if user_sudo else 1)
        .on("/usr/bin/security", out=f"     {identities} valid identities found\n")
        .on("/bin/ls", fn=ls)
        .on("/usr/bin/xcrun", rc=1, err="No Keychain password item found")
    )


def _run(r: FakeRunner) -> dict[str, str]:
    checks = boundary.run_checks(
        r,
        USER,
        Path("/b/home"),
        operator="operator",
        operator_home=HOME,
        notary_profile="cartes-notary",
    )
    return {c.name: c.result for c in checks}


def test_boundary_all_pass() -> None:
    results = _run(_boundary_runner())
    assert set(results.values()) == {"pass"}
    assert "no_read:Keychains" in results and "no_notary_profile" in results


@pytest.mark.parametrize(
    "kwargs,failing",
    [
        ({"admin": True}, "not_admin"),
        ({"identities": "2"}, "no_signing_identities"),
        ({"readable": True}, "no_read:Keychains"),
        ({"user_sudo": True}, "no_sudo"),
    ],
)
def test_boundary_failures(kwargs: dict[str, Any], failing: str) -> None:
    results = _run(_boundary_runner(**kwargs))
    assert results[failing] == "fail"
    with pytest.raises(CartesError, match="boundary not established"):
        boundary.require_pass(
            boundary.run_checks(
                _boundary_runner(**kwargs),
                USER,
                Path("/b/home"),
                operator="operator",
                operator_home=HOME,
            )
        )


def test_boundary_same_user_and_no_sudo() -> None:
    same = boundary.run_checks(
        FakeRunner(), "operator", Path("/h"), operator="operator", operator_home=HOME
    )
    assert same[0].result == "fail"
    nosudo = _run(_boundary_runner(sudo_ok=False))
    assert nosudo["sudo_to_build_user"] == "fail"
    with pytest.raises(CartesError):
        boundary.require_pass([])


def test_sealed_candidate_cannot_gain_files(tmp_path: Path) -> None:
    import os

    tree = tmp_path / "Cartes du Ciel"
    (tree / "skychart.app").mkdir(parents=True)
    (tree / "lib.dylib").write_bytes(b"x")
    build.seal_tree(tree)
    for d in (tree, tree / "skychart.app"):
        assert not os.access(d, os.W_OK)
    with pytest.raises(PermissionError):
        (tree / ".DS_Store").write_bytes(b"finder")
    copy = tmp_path / "copy"
    import shutil

    shutil.copytree(tree, copy)
    build.unseal_tree(copy)
    (copy / "signature").write_bytes(b"ok")
    # sealed trees can still be replaced by the tooling
    build.remove_tree(tree)
    assert not tree.exists()


def test_transfer_replaces_a_sealed_candidate(tmp_path: Path) -> None:
    staged = tmp_path / "stage"
    staged.mkdir()
    (staged / "a").write_bytes(b"1")
    dest = tmp_path / "sign" / "Cartes du Ciel"
    build.transfer_candidate(staged, dest)
    build.seal_tree(dest)
    (staged / "a").write_bytes(b"2")
    build.transfer_candidate(staged, dest)
    assert (dest / "a").read_bytes() == b"2"


@pytest.mark.parametrize("rows", ["/outside/cdc.map\n", "", "/b/src/cdc.map\n/b/src/cdc.map\n"])
def test_map_discovery_fails_closed(rows: str) -> None:
    paths = build.BuildPaths(Path("/b"), Path("/home"), Path("/tc"))
    fake = FakeRunner().on("/usr/bin/find", out=rows)
    with pytest.raises(IntegrityError, match="link map"):
        build.collect_link_maps(fake, executor.LocalExecutor(Path("/home")), paths)
    assert len(fake.calls) == 1


def test_project_python_bootstrap_failure_stops_before_configuring_fetched_code(
    tmp_path: Path, repo_root: Path
) -> None:
    runner = (
        FakeRunner()
        .on("sudo")
        .on("/bin/cat", out="const RevisionStr = '';\n")
        .on("/usr/bin/python3", "-m", "venv", rc=1, err="project Python environment unavailable")
    )
    paths = build.build_paths(tmp_path / "b", "4.3-5054-c1", "arm64")
    with pytest.raises(CommandError):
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
    assert not runner.called("/bin/bash", "./configure")
    assert not runner.called("/usr/bin/make")
