from __future__ import annotations

import plistlib
from pathlib import Path
from typing import Any

import pytest

from cartes import boundary, build, locks
from cartes.errors import CartesError, CommandError, IntegrityError
from cartes.toolchain import Toolchain, check_supported
from tests.fakes import FakeRunner

USER = "_cartesbuild"


def _tc() -> Toolchain:
    return Toolchain(
        "arm64",
        "27.0",
        "27.2",
        "27.2",
        "/sdk",
        "3.2.2",
        "/opt/homebrew/Cellar/fpc/3.2.2/bin/fpc",
        "f" * 64,
        "/opt/homebrew/Cellar/fpc/3.2.2/lib/fpc/3.2.2",
    )


def _tc_lock(repo_root: Path) -> locks.ToolchainArch:
    return locks.load_toolchain(repo_root).for_arch("arm64")


def test_unsupported_toolchain_rejected(repo_root: Path) -> None:
    lock = _tc_lock(repo_root)
    check_supported(_tc(), lock)
    bad = Toolchain(**{**_tc().as_dict(), "fpc": "3.3.1", "xcode": "26.5"})
    with pytest.raises(IntegrityError, match=r"fpc 3\.3\.1.*Xcode 26\.5"):
        check_supported(bad, lock)


def test_every_build_command_runs_as_build_user(tmp_path: Path, repo_root: Path) -> None:
    paths = build.build_paths(tmp_path / "b", "4.3-5054-c1", "arm64")

    def make(argv: list[str]) -> tuple[int, str, str]:
        if "install" in argv:
            (paths.prefix / "skychart.app").mkdir(parents=True, exist_ok=True)
        return 0, "", ""

    r = FakeRunner().on("sudo", fn=make)
    up = locks.load_upstream(repo_root)
    build.build_skychart(
        r,
        USER,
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
    assert any("fpcopts=-CX -XX -Xs -Cs8388608" in j for j in joined)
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
            r,
            USER,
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
    with pytest.raises(CartesError, match="was not produced"):
        build.build_skychart(
            FakeRunner().on("sudo"),
            USER,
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
    lazdir.mkdir(parents=True)
    (lazdir / ".cartes-built").write_text(f"{lock.lazarus_commit} {'f' * 64}\n")
    r = FakeRunner()
    assert (
        build.build_lazarus(r, USER, paths, lock, tmp_path / "s", _tc(), tmp_path / "l") == lazdir
    )
    assert r.calls == []
    other = Toolchain(**{**_tc().as_dict(), "fpc_sha256": "e" * 64})
    r2 = FakeRunner().on("sudo")
    build.build_lazarus(r2, USER, paths, lock, tmp_path / "s", other, tmp_path / "l")
    assert r2.called("lazbuild")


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
