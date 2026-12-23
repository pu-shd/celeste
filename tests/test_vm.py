"""VM build backend, driven entirely by fakes (no Tart, no VM, no network)."""

from __future__ import annotations

import hashlib
import io
import json
import shlex
import tarfile
from collections.abc import Mapping, Sequence
from dataclasses import dataclass, field, replace
from pathlib import Path
from typing import Any
from unittest.mock import patch

import pytest

from cartes import config, fetch, linkmap, locks, native_gui, vm
from cartes.errors import CartesError, CommandError, ConfigError, IntegrityError
from cartes.toolchain import Toolchain
from tests.fakes import FakeRunner

TART = Path("/vmroot/tools/tart-2.41.1/tart.app/Contents/MacOS/tart")
IP = "192.168.64.7"
FPC = "/usr/local/bin/fpc"


@pytest.fixture(autouse=True)
def instant_gui_polls(monkeypatch: pytest.MonkeyPatch) -> None:
    """The in-guest checker's done marker is polled without real sleeping in tests."""
    monkeypatch.setattr(native_gui, "POLL_SECONDS", 0.0)


@pytest.fixture(autouse=True)
def modeled_native_https_guest(monkeypatch: pytest.MonkeyPatch) -> None:
    # This world models transport; exported HTTPS evidence still uses the real validator.
    monkeypatch.setattr("cartes.https_native.collect", lambda *args, **kwargs: Path("modeled"))
    from cartes.boundary import Check

    monkeypatch.setattr(
        "cartes.star_catalog_render.candidate_check",
        lambda *args, **kwargs: Check("render.free_default_stars", "pass", "modeled guest render"),
    )
    monkeypatch.setattr(
        "cartes.optional_star_native.candidate_check",
        lambda *args, **kwargs: Check("catalog.optional_original", "pass", "modeled private flow"),
    )


# --------------------------------------------------------------------------- fakes


@dataclass
class FakeProcess:
    alive: bool = True
    terminated: bool = False
    world: World | None = None

    def poll(self) -> int | None:
        if self.world is not None and self.world.powered_off:
            self.alive = False
        return None if self.alive else 0

    def terminate(self) -> None:
        self.terminated = True
        self.alive = False

    def wait(self, timeout: float | None = None) -> int:
        self.alive = False
        return 0


@dataclass
class FakeLauncher:
    started: list[list[str]] = field(default_factory=list)
    procs: list[FakeProcess] = field(default_factory=list)
    exit_immediately: bool = False
    world: World | None = None

    def start(self, argv: Sequence[str], env: Mapping[str, str], log_path: Path) -> FakeProcess:
        assert env["TART_HOME"].endswith("/tart")
        self.started.append(list(argv))
        if self.world is not None:
            self.world.powered_off = False
        proc = FakeProcess(alive=not self.exit_immediately, world=self.world)
        self.procs.append(proc)
        return proc


@dataclass
class FakeClock:
    now: float = 0.0
    slept: list[float] = field(default_factory=list)

    def sleep(self, seconds: float) -> None:
        self.slept.append(seconds)
        self.now += seconds

    def monotonic(self) -> float:
        return self.now


@dataclass
class World:
    """Scripted Tart + guest. Handlers receive the full argv."""

    tmp: Path
    vms: dict[str, dict[str, Any]] = field(default_factory=dict)
    tart_calls: list[list[str]] = field(default_factory=list)
    remote: list[list[str]] = field(default_factory=list)
    raw: list[str] = field(default_factory=list)
    puts: list[tuple[str, str]] = field(default_factory=list)
    candidate_tar: bytes = b""
    file_hashes: dict[str, str] = field(default_factory=dict)
    overrides: dict[str, tuple[int, str, str]] = field(default_factory=dict)
    fail_on: str | None = None
    ssh_failures: int = 0
    powered_off: bool = False
    # in-guest GUI checker: its report (None: every check passes) and done marker
    gui_report: dict[str, Any] | None = None
    gui_done: bool = True
    gui_starts: list[list[str]] = field(default_factory=list)
    unbounded: list[list[str]] = field(default_factory=list)

    def tart(self, argv: list[str]) -> tuple[int, str, str]:
        args = argv[1:]
        self.tart_calls.append(args)
        cmd = args[0]
        if cmd == "list":
            items = [
                {"Name": n, "Running": False, "State": "stopped", **v} for n, v in self.vms.items()
            ]
            return 0, json.dumps(items), ""
        if cmd == "create":
            self.vms[args[-1]] = {}
        elif cmd == "clone":
            self.vms[args[2]] = {}
        elif cmd == "delete":
            self.vms.pop(args[1], None)
        elif cmd == "rename":
            self.vms[args[2]] = self.vms.pop(args[1])
        elif cmd == "ip":
            return 0, IP + "\n", ""
        return 0, "", ""

    def ssh(self, argv: list[str]) -> tuple[int, str, str]:
        self.raw.append(argv[-1])
        remote = shlex.split(argv[-1])
        assert remote[:2] == ["/usr/bin/env", "-i"]
        i = 2  # skip the environment assignments that precede the command
        while i < len(remote) and "=" in remote[i] and not remote[i].startswith("/"):
            i += 1
        cmd = remote[i:]
        if cmd[:3] == ["/usr/bin/timeout", "-k", "5"]:
            cmd = cmd[4:]  # native_gui.bounded: the guest-side bound
        elif not (cmd[:2] == ["/bin/sh", "-c"] and cmd[2] == native_gui.START_SCRIPT):
            self.unbounded.append(cmd)
        self.remote.append(cmd)
        if cmd[:2] == ["/bin/sh", "-c"] and cmd[2] == native_gui.START_SCRIPT:
            self.gui_starts.append(cmd[4:])
            return 0, "started\n", ""
        if cmd[:2] == ["/bin/test", "-f"] and cmd[2].endswith("/NativeGUI/done"):
            return (0 if self.gui_done else 1), "", ""
        joined = " ".join(cmd)
        if self.fail_on and self.fail_on in joined:
            return 2, "", "Fatal: Compilation aborted"
        if "provision.sh finish" in joined:
            self.powered_off = True  # the guest shuts itself down
        for needle, result in self.overrides.items():
            if needle in joined:
                return result
        if cmd and Path(cmd[-1]).name in {
            "libcrypto.3.dylib",
            "libssl.3.dylib",
            "libjpeg.9.dylib",
            "libpng16.16.dylib",
            "xplanet",
            "profile-driver",
            "optional-original-vectors",
        }:
            if cmd[:2] == ["/usr/bin/lipo", "-archs"]:
                return 0, "arm64\n", ""
            if cmd[:2] == ["/usr/bin/vtool", "-show-build"]:
                return 0, "minos 11.0\n", ""
            if cmd[:2] == ["/usr/bin/otool", "-D"]:
                return 0, cmd[-1] + ":\n@rpath/" + Path(cmd[-1]).name + "\n", ""
            if cmd[:2] == ["/usr/bin/otool", "-L"]:
                from tests.native_fixtures import linked

                return 0, linked(cmd[-1]), ""
        if cmd[:2] == ["/usr/bin/python3", "-c"] and "bmp_summary" in cmd[2]:
            from tests.native_fixtures import render_output

            return render_output(cmd)
        if cmd[:2] == ["/bin/bash", "-c"] and "profile-snapshot-v1" in cmd[2]:
            return (
                0,
                "\0".join(
                    [
                        "PROFILE_SNAPSHOT_V1",
                        ".",
                        "directory",
                        "700",
                        "0",
                        "-",
                        "database/cdc.db",
                        "file",
                        "600",
                        "5",
                        "a" * 64,
                        "END",
                        "",
                    ]
                ),
                "",
            )
        if cmd[:2] == ["/bin/bash", "-c"] and "profile-decision-v1" in cmd[2]:
            return 0, json.dumps({"schema_version": 1, "result": "pass", "decision": cmd[5]}), ""
        if Path(cmd[0]).name == "profile-driver":
            return (
                0,
                "PROFILE_IMPORT result="
                + {"accept": "imported", "decline": "declined"}[cmd[-1]]
                + "\n",
                "",
            )
        if cmd[0] == "/bin/cat" and cmd[-1].endswith("/skychart/revision.inc"):
            return 0, "const RevisionStr = '';\n", ""
        if cmd[0] == "/bin/cat" and cmd[-1].endswith("/cdc_trace.txt"):
            return 0, "Program version : 4.3-5054-c1 g" + "a" * 12 + "\n", ""
        if cmd == ["/usr/bin/true"]:
            if self.ssh_failures:
                self.ssh_failures -= 1
                return 255, "", "Connection refused"
            return 0, "", ""
        table: dict[str, tuple[int, str, str]] = {
            "kern.hv_vmm_present": (0, "1\n", ""),
            "/usr/bin/id -un": (0, "cartes\n", ""),
            f"/bin/ls -d {vm.SHARED_FOLDERS}": (1, "", "ls: No such file or directory"),
            "/usr/bin/sudo -n /usr/bin/true": (1, "", "sudo: a password is required"),
            "find-identity": (0, "     0 valid identities found\n", ""),
            "/bin/sh -c for p in": (0, "authorized_keys\n", ""),
            "notarytool": (1, "", "No Keychain password item found"),
            "sw_vers": (0, "27.2\n", ""),
            "xcode-select -p": (0, "/Library/Developer/CommandLineTools\n", ""),
            "pkgutil": (0, "version: 27.2.0.0.1.1761\n", ""),
            "--show-sdk-version": (0, "27.2\n", ""),
            "--show-sdk-path": (0, "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk\n", ""),
            "/usr/bin/which fpc": (0, "/usr/local/bin/fpc\n", ""),
            "/bin/realpath": (0, FPC + "\n", ""),
            f"{FPC} -iV": (0, "3.2.3\n", ""),
            f"{FPC} -Paarch64 -iTP": (0, "aarch64\n", ""),
            "/bin/cat": (1, "", "No such file"),
            "/usr/bin/open -n": (0, "running 4242\n", ""),
            "/usr/sbin/lsof -p 4242": (
                0,
                "p4242\nn/Users/cartes/CandidateTest/Cartes du Ciel/libcalceph.dylib\n"
                "n/Users/cartes/CandidateTest/Cartes du Ciel/libplan404.dylib\n"
                "n/usr/lib/libSystem.B.dylib\n",
                "",
            ),
            "DiagnosticReports": (0, "", ""),
            "/usr/bin/uname -m": (0, "arm64\n", ""),
            "/usr/bin/xattr -p com.apple.quarantine": (0, "0083;6750a1b2;Safari;\n", ""),
            "/usr/sbin/spctl": (
                0,
                "",
                "x: accepted\nsource=Notarized Developer ID\norigin=Developer ID Application: M\n",
            ),
            "developer-tools-probe": (1, "", ""),
        }
        for needle, result in table.items():
            if needle in joined:
                return result
        if cmd[0] == "/usr/bin/find" and "*.map" in cmd:
            return (
                0,
                "".join(f"{cmd[1]}/{name}\n" for name in linkmap.REQUIRED),
                "",
            )
        if cmd[:3] == ["/usr/bin/shasum", "-a", "256"]:
            digest = self.file_hashes.get(cmd[3], "a" * 64)
            return 0, f"{digest}  {cmd[3]}\n", ""
        return 0, "", ""

    def scp(self, argv: list[str]) -> tuple[int, str, str]:
        src, dst = argv[-2], argv[-1]
        if src.startswith("cartes@") and "/NativeGUI/" in src:
            names = [*native_gui.CHECK_NAMES, native_gui.FIRST_LAUNCH]
            report = self.gui_report or {
                "schema_version": 1,
                "checks": [{"name": n, "result": "pass", "detail": "ok"} for n in names],
            }
            body = json.dumps(report) if src.endswith("/report.json") else ""
            Path(dst).write_text(body)
        elif src.startswith("cartes@"):
            Path(dst).write_bytes(self.candidate_tar)
        else:
            self.puts.append((src, dst))
            remote = dst.split(":", 1)[1]
            if remote not in self.file_hashes and Path(src).is_file():
                self.file_hashes[remote] = hashlib.sha256(Path(src).read_bytes()).hexdigest()
        return 0, "", ""

    def keygen(self, argv: list[str]) -> tuple[int, str, str]:
        if "-f" in argv:
            key = Path(argv[argv.index("-f") + 1])
            key.write_text("PRIVATE")
            key.with_suffix(".pub").write_text(
                "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA cartes-build-vm\n"
            )
        return 0, "", ""

    def runner(self) -> FakeRunner:
        return (
            FakeRunner()
            .on("/usr/bin/ssh-keygen", fn=self.keygen)
            .on(str(TART), fn=self.tart)
            .on("/usr/bin/env", "-u", "SSH_AUTH_SOCK", fn=self._client)
        )

    def _client(self, argv: list[str]) -> tuple[int, str, str]:
        if vm.SCP in argv:
            return self.scp(argv)
        return self.ssh(argv)


def _spec() -> locks.VMSpec:
    return locks.VMSpec(
        "2.41.1",
        "https://github.com/openai/tart/releases/download/2.41.1/tart.tar.gz",
        "e" * 64,
        "9M2P8L4D89",
        "https://updates.cdn-apple.com/x/UniversalMac_27.2_26B123_Restore.ipsw",
        "1" * 40,
        "27.2",
        "26B123",
        "7.0.12",
        "https://github.com/Homebrew/brew/releases/download/7.0.12/Homebrew.pkg",
        "b" * 64,
        100,
    )


def _host(world: World, tmp: Path) -> tuple[vm.VMHost, FakeRunner, FakeLauncher, FakeClock]:
    runner = world.runner()
    paths = vm.VMPaths(tmp / "vmroot")
    launcher, clock = FakeLauncher(world=world), FakeClock()
    host = vm.VMHost(runner, vm.Tart(runner, TART, paths), paths, vm.Resources(8, 16))
    host.launcher, host.clock = launcher, vm.Clock(clock.sleep, clock.monotonic)
    return host, runner, launcher, clock


def _tc_dict() -> dict[str, str]:
    return Toolchain(
        "arm64",
        "27.2",
        "command_line_tools",
        "27.2.0.0.1.1761",
        "27.2",
        "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk",
        "3.2.3",
        FPC,
        "a" * 64,
        "/usr/local/lib/fpc/3.2.3",
    ).as_dict()


def _golden(name: str = "cartes-golden-0123456789abcdef") -> vm.Golden:
    return vm.Golden(name, _tc_dict(), "/Users/cartes/toolchain/lazarus-x", "2026-11-07T00:00:00Z")


def _add_maps(tf: tarfile.TarFile) -> None:
    for name in linkmap.REQUIRED:
        data = (
            b"# Path: /tmp/program\n# Arch: arm64\n# Object files:\n"
            b"[  1] /tmp/cu_planet.o\n# Sections:\n# Symbols:\n"
            b"0x100000000 0x10 [  1] _main\n"
        )
        info = tarfile.TarInfo(f"linkmaps/{name}")
        info.size = len(data)
        tf.addfile(info, io.BytesIO(data))


def _candidate_tar(
    with_app: bool = True,
    link: bool = False,
    maps: bool = True,
    native_evidence: bool = True,
    https_evidence: bool = True,
    profile_driver: bool = True,
    optional_driver: bool = True,
) -> bytes:
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w") as tf:
        names = ["skychart/skychart.app/Contents/Info.plist"] if with_app else ["x/y"]
        for name in names:
            data = b"<plist/>"
            info = tarfile.TarInfo(name)
            info.size = len(data)
            tf.addfile(info, io.BytesIO(data))
        if link:
            info = tarfile.TarInfo("skychart/evil")
            info.type = tarfile.SYMTYPE
            info.linkname = "/Users/operator/.ssh"
            tf.addfile(info)
        if maps:
            _add_maps(tf)
        if native_evidence:
            from tests.native_fixtures import add_render_evidence

            add_render_evidence(tf)
        if https_evidence:
            from tests.https_fixtures import add_to_tar

            add_to_tar(tf)
        if profile_driver:
            from tests.profile_fixtures import add_driver

            add_driver(tf)
        from tests.star_fixtures import add_stars

        add_stars(tf)
        if optional_driver:
            from tests.optional_star_fixtures import add_driver as add_optional_driver

            add_optional_driver(tf)
    return buf.getvalue()


def _build_world(tmp: Path, **kwargs: Any) -> tuple[World, Path, bytes]:
    world = World(tmp, vms={"cartes-golden-0123456789abcdef": {}}, **kwargs)
    tar = world.candidate_tar or _candidate_tar()
    world.candidate_tar = tar
    build_input = tmp / "build-input.tar"
    build_input.write_bytes(b"input")
    world.file_hashes[str(vm.GUEST_INBOX / "build-input.tar")] = hashlib.sha256(
        b"input"
    ).hexdigest()
    world.file_hashes[str(vm.GUEST_INBOX / "candidate.tar")] = hashlib.sha256(tar).hexdigest()
    return world, build_input, tar


def _build(world: World, tmp: Path, repo_root: Path, **kwargs: Any) -> vm.VMBuild:
    host, *_ = _host(world, tmp)
    host_out = tmp / "out"
    host_out.mkdir(exist_ok=True)
    from tests.https_fixtures import pins, write

    pin_path = tmp / "https-pins.json"
    write(pin_path, pins())
    kwargs.setdefault("https_pins", pin_path)
    with patch("cartes.https_native.collect", return_value=Path("modeled")):
        return vm.build_in_vm(
            host,
            _golden(),
            version="4.3-5054-c1",
            arch="arm64",
            upstream=locks.load_upstream(repo_root),
            tc_lock=locks.load_toolchain(repo_root).for_arch("arm64"),
            build_input=tmp / "build-input.tar",
            host_out=host_out,
            log_path=tmp / "build.log",
            notary_profile="cartes-notary",
            **kwargs,
        )


# --------------------------------------------------------------------------- tests


def test_lock_has_vm_spec(repo_root: Path) -> None:
    spec = locks.load_toolchain(repo_root).for_arch("arm64").vm
    assert spec is not None
    assert spec.ipsw_url.startswith("https://updates.cdn-apple.com/")
    assert spec.tart_team_id == "9M2P8L4D89" and len(spec.ipsw_sha1) == 40


def test_lock_pins_fpc_source_built_in_the_vm(repo_root: Path) -> None:
    tc_lock = locks.load_toolchain(repo_root).for_arch("arm64")
    src = tc_lock.fpc_source()
    assert src is not None and tc_lock.fpc_version == "3.2.3"
    assert src.url == "https://gitlab.com/freepascal.org/fpc/source.git"
    assert src.ref == "refs/heads/fixes_3_2"
    assert src.commit == "12e49a77d1c5b801fe8e4a2f77df27aa3dce848b"
    assert "rtl/COPYING.FPC" in src.license_files


def test_fpc_snapshot_is_fetched_by_commit(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path
) -> None:
    tc_lock = locks.load_toolchain(repo_root).for_arch("arm64")
    seen: dict[str, Any] = {}

    def fetch_git(runner: Any, src: Any, dest: Path, *, check_remote_ref: bool = True) -> None:
        seen.update(src=src, check=check_remote_ref)

    def snapshot(runner: Any, tree: Path, commit: str, prefix: str, dest: Path) -> str:
        dest.write_bytes(b"tar")
        return "0" * 64

    monkeypatch.setattr(fetch, "fetch_git", fetch_git)
    monkeypatch.setattr(fetch, "verify_license_files", lambda src, tree: None)
    monkeypatch.setattr(fetch, "git_snapshot", snapshot)
    out = vm.ensure_fpc_snapshot(FakeRunner(), tc_lock, vm.VMPaths(tmp_path))
    assert out.name == f"fpc-{tc_lock.fpc_source().commit}.tar.gz"  # type: ignore[union-attr]
    # fixes_3_2 is a branch that moves on; the pinned commit hash is the anchor
    assert seen["check"] is False and seen["src"].commit.startswith("12e49a77")


def test_golden_name_tracks_every_input(repo_root: Path) -> None:
    tc_lock = locks.load_toolchain(repo_root).for_arch("arm64")
    base = vm.golden_key(_spec(), tc_lock, b"script")
    assert base == vm.golden_key(_spec(), tc_lock, b"script")
    assert base != vm.golden_key(_spec(), tc_lock, b"script v2")
    assert base != vm.golden_key(replace(_spec(), homebrew_sha256="c" * 64), tc_lock, b"script")
    other_laz = replace(tc_lock, lazarus_commit="0" * 40)
    assert base != vm.golden_key(_spec(), other_laz, b"script")
    other_fpc = replace(tc_lock, fpc_commit="1" * 40)
    assert base != vm.golden_key(_spec(), other_fpc, b"script")
    assert vm.golden_name(_spec(), tc_lock, repo_root).startswith(vm.GOLDEN_PREFIX)


def test_vm_names_are_validated() -> None:
    with pytest.raises(ConfigError, match="unexpected name"):
        vm._check_name("my-personal-vm")
    with pytest.raises(ConfigError):
        vm._check_name("cartes-build-x;rm -rf ~")
    assert vm.clone_name("4.3-5054-c1").startswith("cartes-build-4.3-5054-c1-")


def test_run_argv_never_shares_host_directories(tmp_path: Path) -> None:
    tart = vm.Tart(FakeRunner(), TART, vm.VMPaths(tmp_path))
    argv = tart.run_argv("cartes-build-x")
    assert "--no-graphics" in argv and not any(a.startswith("--dir") for a in argv)
    with_prov = tart.run_argv("cartes-provision-x", vm.provisioning_opts("A" * 32))
    assert any(
        a.startswith("--provisioning-opts=") and "enablesRemoteLogin=true" in a for a in with_prov
    )


@pytest.mark.parametrize("password", ["short", "has,comma" * 3, "x=y" * 8, ""])
def test_provisioning_password_is_validated(password: str) -> None:
    with pytest.raises(ConfigError):
        vm.provisioning_opts(password)


def test_guest_ssh_command_is_locked_down(tmp_path: Path) -> None:
    guest = vm.Guest(IP, vm.VMPaths(tmp_path), "cartes-golden-x", "cartes-build-x")
    hostile = '"; rm -rf ~; echo "'
    argv = guest.command(["/bin/echo", hostile, "$(id)"], {"FOO": "a b"})
    assert argv[:3] == ["/usr/bin/env", "-u", "SSH_AUTH_SOCK"]
    assert vm.SSH in argv and "-n" in argv and argv[argv.index("-F") + 1] == "/dev/null"
    opts = set(argv)
    for o in (
        "ForwardAgent=no",
        "IdentitiesOnly=yes",
        "StrictHostKeyChecking=yes",
        "BatchMode=yes",
    ):
        assert o in opts
    assert "HostKeyAlias=cartes-golden-x" in opts
    remote = shlex.split(argv[-1])
    assert remote[-3:] == ["/bin/echo", hostile, "$(id)"]
    assert "FOO=a b" in remote and "HOME=/Users/cartes" in remote
    with pytest.raises(IntegrityError):
        vm.Guest("192.168.64.7; id", vm.VMPaths(tmp_path), "a", "b")


def test_wait_for_ssh_retries_then_times_out(tmp_path: Path) -> None:
    world = World(tmp_path, ssh_failures=2)
    host, runner, _, clock = _host(world, tmp_path)
    guest = vm.Guest(IP, host.paths, "cartes-golden-x", "cartes-build-x")
    vm.wait_for_ssh(runner, guest, host.clock, 600)
    assert len(clock.slept) == 2
    world.ssh_failures = 10**6
    with pytest.raises(CartesError, match=r"did not accept SSH within 60s.*Connection refused"):
        vm.wait_for_ssh(runner, guest, host.clock, 60)


def test_guest_checks_pass(tmp_path: Path) -> None:
    world = World(tmp_path)
    host, runner, *_ = _host(world, tmp_path)
    guest = vm.Guest(IP, host.paths, "a", "cartes-build-x")
    checks = vm.guest_checks(runner, guest, host.tart.run_argv("cartes-build-x"), "cartes-notary")
    assert {c.result for c in checks} == {"pass"}
    names = {c.name for c in checks}
    assert {
        "virtual_machine",
        "no_shared_folders",
        "no_passwordless_sudo",
        "no_notary_profile",
    } <= names


@pytest.mark.parametrize(
    "needle,result,failing",
    [
        ("kern.hv_vmm_present", (0, "0\n", ""), "virtual_machine"),
        (f"/bin/ls -d {vm.SHARED_FOLDERS}", (0, vm.SHARED_FOLDERS, ""), "no_shared_folders"),
        ("/usr/bin/sudo -n /usr/bin/true", (0, "", ""), "no_passwordless_sudo"),
        ("find-identity", (0, "  1 valid identities found\n", ""), "no_signing_identities"),
        ("find-identity", (1, "", "error"), "no_signing_identities"),
        (
            "/bin/sh -c for p in",
            (0, "/Users/cartes/.config/gh\nauthorized_keys\n", ""),
            "no_credentials",
        ),
        ("/bin/sh -c for p in", (0, "authorized_keys\nid_rsa\n", ""), "no_credentials"),
        ("/usr/bin/id -un", (0, "root\n", ""), "guest_account"),
        ("notarytool", (0, "history", ""), "no_notary_profile"),
    ],
)
def test_guest_checks_fail_closed(
    tmp_path: Path, needle: str, result: tuple[int, str, str], failing: str
) -> None:
    world = World(tmp_path, overrides={needle: result})
    host, runner, *_ = _host(world, tmp_path)
    guest = vm.Guest(IP, host.paths, "a", "cartes-build-x")
    checks = {c.name: c.result for c in vm.guest_checks(runner, guest, [], "cartes-notary")}
    assert checks[failing] == "fail"


def test_shared_directory_argv_fails_boundary(tmp_path: Path) -> None:
    world = World(tmp_path)
    host, runner, *_ = _host(world, tmp_path)
    guest = vm.Guest(IP, host.paths, "a", "cartes-build-x")
    checks = {
        c.name: c.result for c in vm.guest_checks(runner, guest, ["tart", "run", "--dir=/Users"])
    }
    assert checks["no_host_shares"] == "fail"


def test_running_refuses_shares_and_early_exit(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    world = World(tmp_path)
    host, _, launcher, _ = _host(world, tmp_path)
    monkeypatch.setattr(
        vm.Tart, "run_argv", lambda self, n, p=None, **k: ["tart", "run", "--dir=/", n]
    )
    with (
        pytest.raises(IntegrityError, match="must not share"),
        vm.running(host, "cartes-build-x", alias="a", log_path=tmp_path / "l"),
    ):
        pass
    assert launcher.started == []
    monkeypatch.undo()
    launcher.exit_immediately = True
    with (
        pytest.raises(CartesError, match="exited immediately"),
        vm.running(host, "cartes-build-x", alias="a", log_path=tmp_path / "l"),
    ):
        pass


def test_build_in_vm_end_to_end(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path)
    result = _build(world, tmp_path, repo_root)
    assert (result.staged / "skychart.app" / "Contents" / "Info.plist").read_bytes() == b"<plist/>"
    assert {c.result for c in result.checks} == {"pass"}
    assert result.toolchain.developer_tools_kind == "command_line_tools"
    # the clone was created from the golden image, stopped, and deleted
    clone = result.clone
    assert ["clone", "cartes-golden-0123456789abcdef", clone] in world.tart_calls
    assert any(c[0] == "stop" and c[-1] == clone for c in world.tart_calls)
    assert world.tart_calls[-1] == ["delete", clone] and clone not in world.vms
    # upstream build ran in the guest, never on the host
    assert any("'fpcopts=-CX -XX -Xs -Cs8388608 -Xm'" in r for r in world.raw)
    assert not any("install_nonfree" in r for r in world.raw)
    assert world.puts == [
        (str(tmp_path / "build-input.tar"), f"cartes@{IP}:{vm.GUEST_INBOX}/build-input.tar")
    ]


def test_vm_revision_stamp_does_not_feed_stdin_to_ssh_without_stdin_support(
    tmp_path: Path, repo_root: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    world, _, _ = _build_world(tmp_path)
    runner = world.runner()
    monkeypatch.setattr(World, "runner", lambda self: runner)
    _build(world, tmp_path, repo_root)
    for command, stdin in zip(runner.calls, runner.stdins, strict=True):
        if stdin is not None and vm.SSH in command:
            assert "-n" not in command, "SSH -n discards the stamped revision input"
    stamps = [command for command in world.remote if "RevisionStr" in " ".join(command)]
    assert len(stamps) == 1, "the revision must be delivered to the guest explicitly"
    assert "5054-c1 g" in stamps[0][-1]


def test_build_failure_still_deletes_clone(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path, fail_on="/usr/bin/make CPU_TARGET=aarch64")
    with pytest.raises(CommandError):
        _build(world, tmp_path, repo_root)
    assert not any(n.startswith(vm.BUILD_PREFIX) for n in world.vms)


def test_keep_vm_leaves_clone(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path)
    result = _build(world, tmp_path, repo_root, keep=True)
    assert result.clone in world.vms


def test_boundary_failure_stops_build(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path, overrides={"kern.hv_vmm_present": (0, "0\n", "")})
    with pytest.raises(CartesError, match="boundary not established: virtual_machine"):
        _build(world, tmp_path, repo_root)
    assert not any("configure" in " ".join(c) for c in world.remote)
    assert not any(n.startswith(vm.BUILD_PREFIX) for n in world.vms)


def test_toolchain_drift_from_golden_rejected(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(
        tmp_path, overrides={"/usr/bin/shasum -a 256 " + FPC: (0, "f" * 64 + "  x\n", "")}
    )
    with pytest.raises(IntegrityError, match="differs from golden"):
        _build(world, tmp_path, repo_root)


def test_transfer_corruption_rejected(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path)
    world.file_hashes[str(vm.GUEST_INBOX / "candidate.tar")] = "0" * 64
    with pytest.raises(IntegrityError, match="hash mismatch"):
        _build(world, tmp_path, repo_root)
    (tmp_path / "2").mkdir()
    world2, _, _ = _build_world(tmp_path / "2")
    world2.file_hashes[str(vm.GUEST_INBOX / "build-input.tar")] = "0" * 64
    with pytest.raises(IntegrityError, match="build input changed"):
        _build(world2, tmp_path / "2", repo_root)


def test_candidate_with_symlink_rejected(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path, candidate_tar=_candidate_tar(link=True))
    with pytest.raises(IntegrityError, match="unsupported member type"):
        _build(world, tmp_path, repo_root)


def _provision_setup(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path, **kwargs: Any
) -> tuple[World, vm.VMHost, FakeLauncher, FakeRunner]:
    tmp_path.mkdir(parents=True, exist_ok=True)
    world = World(tmp_path, **kwargs)
    host, runner, launcher, _ = _host(world, tmp_path)
    for name in ("ipsw", "pkg", "laz.tar.gz"):
        (tmp_path / name).write_bytes(b"x")
    monkeypatch.setattr(vm, "ensure_ipsw", lambda spec, paths: tmp_path / "ipsw")
    monkeypatch.setattr(vm, "ensure_homebrew_pkg", lambda r, spec, paths: tmp_path / "pkg")
    monkeypatch.setattr(vm, "ensure_lazarus_snapshot", lambda r, tc, paths: tmp_path / "laz.tar.gz")
    fpc_snap = tmp_path / "fpc-12e49a77d1c5b801fe8e4a2f77df27aa3dce848b.tar.gz"
    fpc_snap.write_bytes(b"x")
    monkeypatch.setattr(vm, "ensure_fpc_snapshot", lambda r, tc, paths: fpc_snap)
    return world, host, launcher, runner


def test_golden_image_provisioning(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path
) -> None:
    world, host, launcher, runner = _provision_setup(tmp_path, monkeypatch, repo_root)
    tc_lock = locks.load_toolchain(repo_root).for_arch("arm64")
    golden = vm.ensure_golden(host, _spec(), tc_lock, repo_root)
    name = vm.golden_name(_spec(), tc_lock, repo_root)
    tmp_name = vm.PROVISION_PREFIX + name.removeprefix(vm.GOLDEN_PREFIX)
    assert golden.name == name and list(world.vms) == [name]
    assert ["rename", tmp_name, name] in world.tart_calls
    assert any(c[0] == "create" and "--from-ipsw" in c for c in world.tart_calls)
    # first boot used guest provisioning; the password never appeared in runner argv
    password = host.paths.password.read_text().strip()
    assert any(f"password={password}" in " ".join(a) for a in launcher.started)
    assert not any(password in " ".join(c) for c in runner.calls)
    assert host.paths.password in runner.stdins  # sudo password went through stdin
    assert (host.paths.password.stat().st_mode & 0o777) == 0o600
    joined = [" ".join(c) for c in world.remote]
    order = [
        next(i for i, j in enumerate(joined) if needle in j)
        for needle in ("provision.sh toolchain", "provision.sh fpc", "lazbuild")
    ]
    assert order == sorted(order)  # bootstrap tools, then FPC from source, then Lazarus
    assert any(dst.endswith(f"/fpc-{tc_lock.fpc_commit}.tar.gz") for _, dst in world.puts)
    finish = next(i for i, j in enumerate(joined) if j.endswith("provision.sh finish"))
    # after sealing, only the boundary check of a fresh clone runs in a guest
    assert any("kern.hv_vmm_present" in j for j in joined[finish + 1 :])
    assert not any("provision.sh" in j for j in joined[finish + 1 :])
    meta = json.loads(host.paths.golden_meta(name).read_text())
    assert meta["toolchain"]["developer_tools_kind"] == "command_line_tools"
    # reused on the next call
    world.tart_calls.clear()
    assert vm.ensure_golden(host, _spec(), tc_lock, repo_root) == golden
    assert not any(c[0] == "create" for c in world.tart_calls)


def test_failed_provisioning_deletes_partial_image(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path
) -> None:
    world, host, _, _ = _provision_setup(
        tmp_path, monkeypatch, repo_root, fail_on="provision.sh toolchain"
    )
    tc_lock = locks.load_toolchain(repo_root).for_arch("arm64")
    with pytest.raises(CommandError):
        vm.ensure_golden(host, _spec(), tc_lock, repo_root)
    assert world.vms == {}
    assert not any(host.paths.root.glob("golden/*.json"))


def test_unsupported_guest_toolchain_fails_provisioning(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path
) -> None:
    world, host, _, _ = _provision_setup(
        tmp_path, monkeypatch, repo_root, overrides={f"{FPC} -iV": (0, "3.3.1\n", "")}
    )
    tc_lock = locks.load_toolchain(repo_root).for_arch("arm64")
    with pytest.raises(IntegrityError, match=r"fpc 3\.3\.1"):
        vm.ensure_golden(host, _spec(), tc_lock, repo_root)
    assert world.vms == {}


def test_clean_removes_only_stale_vms(tmp_path: Path) -> None:
    world = World(
        tmp_path,
        vms={
            "cartes-build-4.3-5054-c1-aaaa": {},
            "cartes-provision-0123": {},
            "cartes-golden-current": {},
            "cartes-golden-old": {},
            "cartes-build-running": {"Running": True},
            "personal-vm": {},
        },
    )
    host, *_ = _host(world, tmp_path)
    removed = vm.clean(host, "cartes-golden-current", goldens=False)
    assert sorted(removed) == ["cartes-build-4.3-5054-c1-aaaa", "cartes-provision-0123"]
    assert vm.clean(host, "cartes-golden-current", goldens=True) == ["cartes-golden-old"]
    assert sorted(world.vms) == ["cartes-build-running", "cartes-golden-current", "personal-vm"]


def test_tart_signature_must_match_team(tmp_path: Path) -> None:
    paths = vm.VMPaths(tmp_path)
    paths.tart_app("2.41.1").mkdir(parents=True)
    ok = (
        FakeRunner()
        .on("/usr/bin/codesign", "--verify")
        .on("/usr/bin/codesign", "-dv", err="Identifier=x\nTeamIdentifier=9M2P8L4D89\n")
        .on("/usr/sbin/spctl", out="accepted\nsource=Notarized Developer ID\n", err=": accepted")
    )
    assert vm.ensure_tart(ok, _spec(), paths).name == "tart"
    wrong = ok.on("/usr/bin/codesign", "-dv", err="TeamIdentifier=AAAAAAAAAA\n")
    with pytest.raises(IntegrityError, match="not signed by Team 9M2P8L4D89"):
        vm.ensure_tart(wrong, _spec(), paths)
    rejected = (
        FakeRunner()
        .on("/usr/bin/codesign", "--verify")
        .on("/usr/bin/codesign", "-dv", err="TeamIdentifier=9M2P8L4D89\n")
        .on("/usr/sbin/spctl", rc=3, err="rejected")
    )
    with pytest.raises(IntegrityError, match="Gatekeeper rejects"):
        vm.ensure_tart(rejected, _spec(), paths)


def test_download_verified(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    with pytest.raises(IntegrityError, match="non-HTTPS"):
        vm.download_verified("http://x/y", tmp_path / "y", algorithm="sha1", digest="0" * 40)
    existing = tmp_path / "f.ipsw"
    existing.write_bytes(b"image")
    digest = hashlib.sha1(b"image").hexdigest()  # noqa: S324 - Apple publishes SHA-1
    assert (
        vm.download_verified("https://x/f", existing, algorithm="sha1", digest=digest) == existing
    )

    class Resp(io.BytesIO):
        status = 206

        def __enter__(self) -> Resp:
            return self

        def __exit__(self, *a: object) -> None:
            return None

    seen: list[dict[str, str]] = []

    def urlopen(req: Any, timeout: float) -> Resp:
        seen.append(dict(req.headers))
        return Resp(b"age")

    monkeypatch.setattr("urllib.request.urlopen", urlopen)
    dest = tmp_path / "g.ipsw"
    dest.with_name("g.ipsw.partial").write_bytes(b"im")
    assert vm.download_verified("https://x/g", dest, algorithm="sha1", digest=digest) == dest
    assert seen[0]["Range"] == "bytes=2-" and dest.read_bytes() == b"image"
    with pytest.raises(IntegrityError, match="sha1 mismatch"):
        vm.download_verified("https://x/h", tmp_path / "h", algorithm="sha1", digest="0" * 40)
    assert not (tmp_path / "h.partial").exists()


def test_vm_config_validation(tmp_path: Path) -> None:
    env = {
        "CARTES_BUILD_BACKEND": "vm",
        "CARTES_VM_ROOT": str(tmp_path / "vm"),
        "CARTES_BUILD_ROOT": str(tmp_path / "build"),
        "CARTES_VM_CPUS": "8",
        "CARTES_VM_MEMORY_GB": "16",
    }
    cfg = config.vm(env)
    assert (cfg.cpus, cfg.memory_gb) == (8, 16)
    for key, bad in [
        ("CARTES_VM_CPUS", "1"),
        ("CARTES_VM_CPUS", "eight"),
        ("CARTES_VM_MEMORY_GB", "4"),
        ("CARTES_VM_ROOT", "relative/vm"),
    ]:
        with pytest.raises(ConfigError):
            config.vm({**env, key: bad})
    with pytest.raises(ConfigError, match="CARTES_BUILD_BACKEND"):
        config.backend({"CARTES_BUILD_BACKEND": "docker"})
    with pytest.raises(
        ConfigError, match=r"CARTES_(SIGN|VM)_ROOT and CARTES_(SIGN|VM)_ROOT must not overlap"
    ):
        config.check_root_separation(
            tmp_path / "b", tmp_path / "s", tmp_path / "state", tmp_path / "s" / "vm"
        )


def test_provision_script_refuses_to_run_on_the_host(repo_root: Path) -> None:
    import subprocess

    # An unknown mode makes this harmless even when the test itself runs inside a VM.
    in_vm = (
        subprocess.run(
            ["/usr/sbin/sysctl", "-n", "kern.hv_vmm_present"],
            capture_output=True,
            text=True,
            check=False,
        ).stdout.strip()
        == "1"
        if Path("/usr/sbin/sysctl").exists()
        else False
    )
    res = subprocess.run(
        ["bash", str(repo_root / "vm" / "provision.sh"), "not-a-mode"],
        capture_output=True,
        text=True,
        check=False,
        env={"PATH": "/usr/bin:/bin"},
    )
    assert res.returncode != 0
    assert ("usage" if in_vm else "refusing to run outside a VM") in res.stderr


def test_build_stage_with_vm_backend_records_boundary(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path
) -> None:
    import plistlib

    from cartes import stages
    from cartes.state import StateStore

    plist = plistlib.dumps({"CFBundleShortVersionString": "1.0", "CFBundleExecutable": "skychart"})
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w") as tf:
        info = tarfile.TarInfo("skychart/skychart.app/Contents/Info.plist")
        info.size = len(plist)
        tf.addfile(info, io.BytesIO(plist))
        for role in ("skychart", "varobs"):
            if role == "varobs":
                info = tarfile.TarInfo(f"skychart/{role}.app/Contents/Info.plist")
                info.size = len(plist)
                varobs_plist = plistlib.dumps(
                    {"CFBundleShortVersionString": "1.0", "CFBundleExecutable": role}
                )
                info.size = len(varobs_plist)
                tf.addfile(info, io.BytesIO(varobs_plist))
            info = tarfile.TarInfo(f"skychart/{role}.app/Contents/MacOS/{role}")
            info.size = 6
            info.mode = 0o755
            tf.addfile(info, io.BytesIO(b"binary"))
        info = tarfile.TarInfo("skychart/catgen")
        info.size = 6
        info.mode = 0o755
        tf.addfile(info, io.BytesIO(b"binary"))
        _add_maps(tf)
        from tests.native_fixtures import add_render_evidence

        add_render_evidence(tf)
        from tests.https_fixtures import add_to_tar

        add_to_tar(tf)
        from tests.profile_fixtures import add_driver

        add_driver(tf)
        from tests.star_fixtures import add_stars

        add_stars(tf)
        from tests.optional_star_fixtures import add_driver as add_optional_driver

        add_optional_driver(tf)
    world, build_input, _ = _build_world(tmp_path, candidate_tar=buf.getvalue())
    host, *_ = _host(world, tmp_path)
    monkeypatch.setattr(vm, "make_host", lambda *a, **k: host)
    monkeypatch.setattr(vm, "ensure_golden", lambda *a, **k: _golden())
    env = {
        "CARTES_STATE_ROOT": str(tmp_path / "state"),
        "CARTES_SIGN_ROOT": str(tmp_path / "sign"),
        "CARTES_BUILD_ROOT": str(tmp_path / "build"),
        "CARTES_BUILD_BACKEND": "vm",
        "CARTES_VM_ROOT": str(tmp_path / "vmroot"),
        "CARTES_VM_CPUS": "8",
        "CARTES_VM_MEMORY_GB": "16",
    }
    candidate = locks.load_upstream(repo_root).upstream_version + "-c1"
    ctx = stages.Context(repo_root, world.runner(), env, candidate)
    with StateStore(ctx.state_root, ctx.version, "arm64").open(create=True) as st:
        st.complete("prepared", {"build_input": build_input}, {"provisional": True})
    from tests.test_legal_assets import fixture as legal_fixture

    legal_fixture(ctx.work() / "prepared")
    from tests.https_fixtures import pins, write

    write(ctx.work() / "prepared/sources/skychart/tests/https/expected.json", pins())
    from tests.branding_fixtures import write_source

    write_source(ctx.work() / "prepared/sources/skychart")
    data = stages.build_stage(ctx)
    with ctx.store().open() as stored:
        from cartes.profile_native import validate_driver

        validate_driver(stored.output("built", "profile_import_driver"))
        from cartes.star_catalog_native import validate_export

        validate_export(stored.output("built", "native_star_report").parent)
    assert data["sbom"]["result"] == "pass"
    assert data["sbom"]["files"] > 20
    assert data["legal_assets"]["result"] == "pass"
    assert (Path(data["candidate_dir"]) / "NOTICES.txt").is_file()
    assert data["boundary"]["backend"] == "vm"
    assert data["boundary"]["environment"] == "cartes-golden-0123456789abcdef"
    assert {c["result"] for c in data["boundary"]["checks"]} == {"pass"}
    assert data["toolchain"]["developer_tools_kind"] == "command_line_tools"
    assert Path(data["candidate_dir"]).name == "Example Observatory"
    from cartes.branding import load, validate_distribution

    identity = load(ctx.work() / "prepared/sources/skychart")
    validate_distribution(Path(data["candidate_dir"]), expected=identity)
    assert data["candidate"]["version_plists"] == sorted(
        app.bundle_name + "/Contents/Info.plist" for app in identity.applications
    )
    with ctx.store().open() as st:
        assert st.output("built", "link_map_archive").is_file()
    assert Path(data["candidate_dir"]).is_relative_to(tmp_path / "sign")
    import os

    assert not os.access(data["candidate_dir"], os.W_OK)  # sealed
    # ...and the sealed tree is exactly what the manifest records
    manifest = ctx.work() / "candidate-manifest.json"
    stages._check_tree(manifest, Path(data["candidate_dir"]))


def test_stage_without_backend_fails_fast(tmp_path: Path, repo_root: Path) -> None:
    from cartes import stages

    env = {"CARTES_STATE_ROOT": str(tmp_path / "s"), "CARTES_SIGN_ROOT": str(tmp_path / "w")}
    ctx = stages.Context(repo_root, FakeRunner(), env, "4.3-5054-c1")
    with pytest.raises(ConfigError, match="CARTES_BUILD_BACKEND is not set"):
        stages.build_stage(ctx)
    with pytest.raises(ConfigError, match="CARTES_VM_ROOT is not set"):
        stages.vm_status(stages.Context(repo_root, FakeRunner(), env, ""))
    with pytest.raises(ConfigError, match="requires --version"):
        stages.Context(repo_root, FakeRunner(), env, "").store()


SOFTWAREUPDATE_27 = """Software Update Tool

Finding available software
Software Update found the following new or updated software:
* Label: Command Line Tools for Xcode 27.2-27.2
\tTitle: Command Line Tools for Xcode 27.2, Version: 27.2, Size: 521120KiB, Recommended: YES,
"""
SOFTWAREUPDATE_OLD = """* Label: Command Line Tools for Xcode-15.3
\tTitle: Command Line Tools for Xcode, Version: 15.3
* Label: Command Line Tools for Xcode-16.10
\tTitle: Command Line Tools for Xcode, Version: 16.10
* Label: Command Line Tools for Xcode-16.9
* Label: macOS Tahoe 26.1-25B78
"""


@pytest.mark.parametrize(
    "listing,label",
    [
        (SOFTWAREUPDATE_27, "Command Line Tools for Xcode 27.2-27.2"),
        (SOFTWAREUPDATE_OLD, "Command Line Tools for Xcode-16.10"),
    ],
)
def test_provision_script_selects_newest_clt_label(
    repo_root: Path, listing: str, label: str
) -> None:
    import subprocess

    res = subprocess.run(
        ["bash", str(repo_root / "vm" / "provision.sh"), "select-clt-label"],
        input=listing,
        capture_output=True,
        text=True,
        check=False,
        env={"PATH": "/usr/bin:/bin"},
    )
    assert res.returncode == 0, res.stderr
    assert res.stdout == label + "\n"


def test_provision_script_reports_listing_without_clt(repo_root: Path) -> None:
    import subprocess

    res = subprocess.run(
        ["bash", str(repo_root / "vm" / "provision.sh"), "select-clt-label"],
        input="* Label: macOS Tahoe 26.1-25B78\n",
        capture_output=True,
        text=True,
        check=False,
        env={"PATH": "/usr/bin:/bin"},
    )
    assert res.returncode != 0
    assert "does not offer the Command Line Tools" in res.stderr and "macOS Tahoe" in res.stderr


def test_provision_script_retries_until_clt_is_listed(repo_root: Path, tmp_path: Path) -> None:
    import subprocess

    counter = tmp_path / "count"
    fake = tmp_path / "softwareupdate"
    fake.write_text(
        "#!/bin/bash\n"
        f'n=$(cat "{counter}" 2>/dev/null || echo 0); echo $((n + 1)) > "{counter}"\n'
        'if [ "$n" -lt 2 ]; then echo "No new software available."; exit 0; fi\n'
        "printf '%s\\n' '* Label: Command Line Tools for Xcode 27.2-27.2'\n"
    )
    fake.chmod(0o755)
    res = subprocess.run(
        ["bash", str(repo_root / "vm" / "provision.sh"), "wait-clt-label", "5", "0"],
        capture_output=True,
        text=True,
        check=False,
        env={"PATH": "/usr/bin:/bin", "CARTES_SOFTWAREUPDATE": str(fake)},
    )
    assert res.returncode == 0, res.stderr
    assert res.stdout == "Command Line Tools for Xcode 27.2-27.2\n"
    assert counter.read_text().strip() == "3"
    counter.write_text("-100")
    res = subprocess.run(
        ["bash", str(repo_root / "vm" / "provision.sh"), "wait-clt-label", "2", "0"],
        capture_output=True,
        text=True,
        check=False,
        env={"PATH": "/usr/bin:/bin", "CARTES_SOFTWAREUPDATE": str(fake)},
    )
    assert res.returncode != 0
    assert "after 2 attempts" in res.stderr and "No new software available" in res.stderr


@pytest.mark.parametrize("finish_rc", [0, 255])
def test_provisioning_vm_powers_itself_off(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path, finish_rc: int
) -> None:
    overrides = {"provision.sh finish": (finish_rc, "", "Connection closed by remote host")}
    world, host, _, _ = _provision_setup(tmp_path, monkeypatch, repo_root, overrides=overrides)
    tc_lock = locks.load_toolchain(repo_root).for_arch("arm64")
    golden = vm.ensure_golden(host, _spec(), tc_lock, repo_root)
    tmp_name = vm.PROVISION_PREFIX + golden.name.removeprefix(vm.GOLDEN_PREFIX)
    # Never cut the power on the provisioning VM: unflushed writes would be lost.
    assert not any(c[0] == "stop" and c[-1] == tmp_name for c in world.tart_calls)


def test_provisioning_finish_failure_is_not_ignored(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path
) -> None:
    overrides = {"provision.sh finish": (1, "", "FAILED: something")}
    world, host, _, _ = _provision_setup(tmp_path, monkeypatch, repo_root, overrides=overrides)
    tc_lock = locks.load_toolchain(repo_root).for_arch("arm64")
    with pytest.raises(CommandError):
        vm.ensure_golden(host, _spec(), tc_lock, repo_root)
    assert world.vms == {}


def test_golden_image_is_boundary_checked_before_use(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path
) -> None:
    world, host, _, _ = _provision_setup(tmp_path, monkeypatch, repo_root)
    tc_lock = locks.load_toolchain(repo_root).for_arch("arm64")
    golden = vm.ensure_golden(host, _spec(), tc_lock, repo_root)
    assert any(c[0] == "clone" and c[1] == golden.name for c in world.tart_calls)
    assert list(world.vms) == [golden.name]

    world2, host2, _, _ = _provision_setup(
        tmp_path / "b",
        monkeypatch,
        repo_root,
        overrides={"/usr/bin/sudo -n /usr/bin/true": (0, "", "")},
    )
    with pytest.raises(CartesError, match="no_passwordless_sudo"):
        vm.ensure_golden(host2, _spec(), tc_lock, repo_root)
    assert world2.vms == {}
    assert not any(host2.paths.root.glob("golden/*.json"))


def _candidate(tmp: Path) -> Path:
    cand = tmp / "cand" / "Cartes du Ciel"
    (cand / "skychart.app" / "Contents" / "MacOS").mkdir(parents=True)
    (cand / "skychart.app" / "Contents" / "MacOS" / "skychart").write_bytes(b"bin")
    (cand / "libcalceph.dylib").write_bytes(b"lib")
    return cand


def _vm_candidate_test(
    tmp: Path, gui: bool = True, identity: Any = None, **world: Any
) -> tuple[dict[str, Any], World, FakeLauncher, FakeRunner]:
    w = World(tmp, vms={"cartes-golden-0123456789abcdef": {}}, **world)
    host, _, launcher, _ = _host(w, tmp)
    report = vm.candidate_test(
        host,
        _golden(),
        "4.3-5054-c1",
        _candidate(tmp),
        "c" * 64,
        gui=gui,
        evidence=tmp / "gui-evidence",
        notify=lambda _m: None,
    )
    assert isinstance(host.runner, FakeRunner)
    return report, w, launcher, host.runner


def test_vm_candidate_test_produces_complete_report(tmp_path: Path, repo_root: Path) -> None:
    from cartes import nativetest
    from cartes.schemas import validate

    report, w, launcher, _ = _vm_candidate_test(tmp_path)
    validate("native-test", report, repo_root, label="vm report")
    assert report["kind"] == "candidate" and report["subject_sha256"] == "c" * 64
    assert (report["macos"], report["hardware_arch"]) == ("27.2", "arm64")
    results = {c["name"]: c["result"] for c in report["checks"]}
    for name in nativetest.REQUIRED_REPORT_CHECKS["candidate"]:
        if name != "launch.with_existing_upstream_profile":
            assert results[name] == "pass", name
    launch = next(c for c in report["checks"] if c["name"] == "launch.skychart")
    assert "libcalceph.dylib" in launch["detail"] and "libSystem" not in launch["detail"]
    # the former manual questions are answered by the in-guest checker, not a person
    kinds = {c["name"]: c["kind"] for c in report["checks"]}
    assert all(kinds[name] == "automated" for name in nativetest.MANUAL_PROMPTS)
    assert w.gui_starts and w.gui_starts[0][-2:] == ["plain", config.PROFILE_CONFIG_VERSION]
    assert (tmp_path / "gui-evidence/report.json").is_file()
    # the test VM shows a window and is a throwaway clone
    assert "--no-graphics" not in launcher.started[0]
    assert not any(n.startswith(vm.BUILD_PREFIX) for n in w.vms)
    assert any(dst.endswith("/CandidateTest/candidate.tar") for _, dst in w.puts)
    joined = [" ".join(c) for c in w.remote]
    assert any(j.startswith("/usr/bin/pkill -x skychart") for j in joined)


def test_vm_candidate_test_automated_only_is_incomplete(tmp_path: Path, repo_root: Path) -> None:
    from cartes import nativetest

    report, w, _, _ = _vm_candidate_test(tmp_path, gui=False)
    assert w.gui_starts == []
    path = tmp_path / "r.json"
    path.write_text(json.dumps(report))
    with pytest.raises(IntegrityError, match="incomplete or failing"):
        nativetest.import_report(
            path, repo_root, kind="candidate", subject_sha256="c" * 64, arch="arm64"
        )


@pytest.mark.parametrize(
    "overrides,failing",
    [
        ({"/usr/bin/open -n": (1, "exited\n", "")}, "launch.skychart"),
        ({"DiagnosticReports": (0, "/x/skychart-2026-11-08.ips\n", "")}, "no_crash_report"),
        ({"DiagnosticReports": (1, "", "find: permission denied")}, "no_crash_report"),
    ],
)
def test_vm_candidate_test_failures(
    tmp_path: Path, overrides: dict[str, tuple[int, str, str]], failing: str
) -> None:
    report, *_ = _vm_candidate_test(tmp_path, overrides=overrides)
    assert {c["name"]: c["result"] for c in report["checks"]}[failing] == "fail"


def test_vm_candidate_test_gui_failure_fails_the_check(tmp_path: Path) -> None:
    """A failing in-guest check, and a check the guest left out, both fail the report."""
    report, *_ = _vm_candidate_test(
        tmp_path,
        gui_report={
            "schema_version": 1,
            "checks": [{"name": "render.default_chart", "result": "fail", "detail": "blank"}],
        },
    )
    results = {c["name"]: c["result"] for c in report["checks"]}
    assert results["render.default_chart"] == "fail"
    assert results["details.html"] == "fail"


def test_native_test_ssh_calls_are_bounded(tmp_path: Path) -> None:
    """Regression: an unbounded guest command (xplanet --version) once held an SSH
    session for 53 minutes. Every native-test SSH/SCP call now has a host timeout of
    at most five minutes, and every guest command runs under the guest's timeout
    except the start command, which detaches at once."""
    for run in (_vm_candidate_test, _vm_final_test):
        sub = tmp_path / run.__name__
        sub.mkdir()
        *_, runner = run(sub)
        assert runner.timeouts and all(
            t is not None and t <= 300
            for argv, t in zip(runner.calls, runner.timeouts, strict=True)
            if vm.SSH in argv or vm.SCP in argv
        )
    world = World(tmp_path / "w")
    assert world.unbounded == []
    for run in (_vm_candidate_test, _vm_final_test):
        sub = tmp_path / ("u" + run.__name__)
        sub.mkdir()
        _, w, *_ = run(sub)
        assert w.unbounded == [], w.unbounded


def test_hung_gui_checker_fails_within_its_bound(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    """A guest checker that never finishes (a dialog nobody answers, a hung app) fails
    every GUI check once the host deadline passes; the host never waits unbounded."""
    now = [0.0]
    polls: list[float] = []

    def sleep(seconds: float) -> None:
        polls.append(seconds)
        now[0] += 60

    monkeypatch.setattr(
        vm,
        "_gui_checks",
        lambda runner, guest, target, evidence, notify: native_gui.run(
            runner,
            guest,
            target,
            vm.GUEST_HOME / "NativeGUI",
            evidence,
            sleep=sleep,
            clock=lambda: now[0],
            notify=notify,
        ),
    )
    report, *_ = _vm_candidate_test(tmp_path, gui_done=False)
    results = {c["name"]: c for c in report["checks"]}
    for name in native_gui.CHECK_NAMES:
        assert results[name]["result"] == "fail"
        assert "did not finish" in results[name]["detail"]
    limit = native_gui.GUEST_BUDGET + native_gui.HOST_GRACE
    assert len(polls) <= limit // 60 + 1


def test_vm_candidate_test_requires_guest_boundary(tmp_path: Path) -> None:
    with pytest.raises(CartesError, match="boundary"):
        _vm_candidate_test(tmp_path, overrides={"kern.hv_vmm_present": (0, "0\n", "")})


@pytest.mark.parametrize("crash", [False, True])
def test_test_stage_runs_vm_candidate_test(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path, crash: bool
) -> None:
    from cartes import inventory, nativetest, stages
    from cartes.boundary import Check
    from cartes.state import StateStore

    w = World(
        tmp_path,
        vms={"cartes-golden-0123456789abcdef": {}},
        overrides={"DiagnosticReports": (0, "/x/skychart-2026-11-08.ips\n", "")} if crash else {},
    )
    host, *_ = _host(w, tmp_path)
    monkeypatch.setattr(vm, "make_host", lambda *a, **k: host)
    monkeypatch.setattr(vm, "ensure_golden", lambda *a, **k: _golden())
    monkeypatch.setattr(
        nativetest, "structural_checks", lambda *a: [Check("required_files", "pass", "")]
    )
    env = {
        "CARTES_STATE_ROOT": str(tmp_path / "state"),
        "CARTES_SIGN_ROOT": str(tmp_path / "sign"),
        "CARTES_BUILD_ROOT": str(tmp_path / "build"),
        "CARTES_BUILD_BACKEND": "vm",
        "CARTES_VM_ROOT": str(tmp_path / "vmroot"),
        "CARTES_VM_CPUS": "8",
        "CARTES_VM_MEMORY_GB": "16",
    }
    ctx = stages.Context(repo_root, w.runner(), env, "4.3-5054-c1")
    cand = _candidate(tmp_path)
    from cartes import branding
    from tests.branding_fixtures import upstream_distribution, write_source

    source = write_source(ctx.work() / "prepared/sources/skychart")
    # Keep the legacy tree as the separately exercised upstream baseline.
    baseline = cand
    cand = upstream_distribution(tmp_path / "product")
    branding.apply_to_distribution(cand, branding.load(source))
    manifest = tmp_path / "candidate-manifest.json"
    inventory.write_manifest(cand, inventory.scan(cand), manifest, {"kind": "candidate"})
    prepared = tmp_path / "in.tar"
    prepared.write_bytes(b"x")
    from tests.https_fixtures import pins, write, write_export

    https_directory = tmp_path / "https-evidence"
    write_export(https_directory)
    write(ctx.work() / "prepared/sources/skychart/tests/https/expected.json", pins())
    from tests.profile_fixtures import write_driver

    import_driver = write_driver(tmp_path / "profile-driver")
    from tests.star_fixtures import APPLICATION
    from tests.star_fixtures import report as star_report

    star_directory = tmp_path / "star-evidence"
    star_directory.mkdir()
    (star_directory / "report.json").write_text(json.dumps(star_report()))
    (star_directory / "application-vectors.txt").write_text(APPLICATION)
    with StateStore(ctx.state_root, ctx.version, "arm64").open(create=True) as st:
        st.complete("prepared", {"build_input": prepared}, {"provisional": True})
        st.complete(
            "built",
            {
                "manifest": manifest,
                "native_https_report": https_directory / "cases.json",
                "native_star_report": star_directory / "report.json",
                "profile_import_driver": import_driver,
                "optional_star_driver": import_driver,
            },
            {"candidate_dir": str(cand)},
        )
    monkeypatch.setattr(stages, "upstream_profile_baseline", lambda _: baseline)
    monkeypatch.setattr(vm, "find_golden", lambda *a: _golden())
    if crash:
        with pytest.raises(IntegrityError, match="no_crash_report"):
            stages.test_stage(ctx, None, gui=False)
        return
    partial = stages.test_stage(ctx, None, gui=False)
    assert partial["automated_only"] is True
    https_checks = [c for c in partial["checks"] if c["name"] == "network.https_pins"]
    assert len(https_checks) == 1 and https_checks[0]["result"] == "pass"
    star_checks = [c for c in partial["checks"] if c["name"] == "catalog.free_default"]
    assert len(star_checks) == 1 and star_checks[0]["result"] == "pass"
    renders = [c for c in partial["checks"] if c["name"] == "render.free_default_stars"]
    assert len(renders) == 1 and renders[0]["result"] == "pass"
    with StateStore(ctx.state_root, ctx.version, "arm64").open() as st:
        assert not st.completed("tested")
    data = stages.test_stage(ctx, None)
    assert data["native"]["failed"] == 0
    with StateStore(ctx.state_root, ctx.version, "arm64").open() as st:
        assert st.completed("tested")
    env.pop("CARTES_BUILD_BACKEND")
    with pytest.raises(ConfigError, match="--report"):
        stages.test_stage(stages.Context(repo_root, w.runner(), env, "4.3-5054-c1"), None)


def test_clean_image_has_no_toolchain(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, repo_root: Path
) -> None:
    world, host, _, _ = _provision_setup(tmp_path, monkeypatch, repo_root)
    clean = vm.ensure_clean(host, _spec(), repo_root)
    assert clean.name.startswith(vm.CLEAN_PREFIX) and list(world.vms) == [clean.name]
    joined = [" ".join(c) for c in world.remote]
    assert not any("provision.sh toolchain" in j or "provision.sh fpc" in j for j in joined)
    assert any(j.endswith("provision.sh finish") for j in joined)
    assert any(c[0] == "clone" and c[1] == clean.name for c in world.tart_calls)  # sealed check
    assert host.paths.golden_meta(clean.name).is_file()
    world.tart_calls.clear()
    assert vm.ensure_clean(host, _spec(), repo_root) == clean
    assert not any(c[0] == "create" for c in world.tart_calls)
    # independent of the toolchain lock: same IPSW and script -> same clean image
    assert vm.clean_name(_spec(), repo_root) == clean.name


def _vm_final_test(
    tmp: Path, gui: bool = True, identity: Any = None, **world: Any
) -> tuple[dict[str, Any], World, FakeLauncher, FakeRunner]:
    w = World(tmp, vms={"cartes-clean-0123456789abcdef": {}}, **world)
    host, _, launcher, _ = _host(w, tmp)
    dmg = tmp / "cartes-du-ciel-4.3-5054-c1-macos-arm64.dmg"
    dmg.write_bytes(b"dmg bytes")
    clean = vm.Golden("cartes-clean-0123456789abcdef", {}, "", "2026-11-08T00:00:00Z")
    report = vm.final_test(
        host,
        clean,
        "4.3-5054-c1",
        dmg,
        hashlib.sha256(b"dmg bytes").hexdigest(),
        gui=gui,
        evidence=tmp / "gui-evidence",
        identity=identity,
        notify=lambda _m: None,
    )
    assert isinstance(host.runner, FakeRunner)
    return report, w, launcher, host.runner


def test_vm_final_test_produces_importable_report(tmp_path: Path, repo_root: Path) -> None:
    from cartes import nativetest
    from cartes.schemas import validate

    report, w, launcher, _ = _vm_final_test(tmp_path)
    dmg = tmp_path / "cartes-du-ciel-4.3-5054-c1-macos-arm64.dmg"
    validate("native-test", report, repo_root, label="final")
    assert report["kind"] == "final" and report["operator_toolchain_present"] is False
    results = {c["name"]: c["result"] for c in report["checks"]}
    for name in nativetest.REQUIRED_REPORT_CHECKS["final"]:
        assert results[name] == "pass", name
    path = tmp_path / "final.json"
    path.write_text(json.dumps(report))
    summary = nativetest.import_report(
        path, repo_root, kind="final", subject_sha256=report["subject_sha256"], arch="arm64"
    )
    assert summary["failed"] == 0
    joined = [" ".join(c) for c in w.remote]
    # quarantined like a browser download, installed from the mounted image, launched
    assert any(j.startswith("/usr/bin/xattr -w com.apple.quarantine 0083;") for j in joined)
    assert any("/usr/bin/hdiutil attach" in j and "-readonly" in j for j in joined)
    assert any(j.startswith("/bin/cp -R") and j.endswith(" /Applications") for j in joined)
    assert any("/Applications/Cartes du Ciel/skychart.app" in r for r in w.raw)
    assert "--no-graphics" not in launcher.started[0]
    assert not any(n.startswith(vm.BUILD_PREFIX) for n in w.vms)
    assert any(dst.endswith(f"/Downloads/{dmg.name}") for _, dst in w.puts)
    # the GUI checker meets the quarantined download and reports its first launch
    assert results[native_gui.FIRST_LAUNCH] == "pass"
    app = "/Applications/Cartes du Ciel/skychart.app"
    assert w.gui_starts[0][1:] == [
        str(native_gui.GUEST_BUDGET),
        app,
        "skychart",
        "/Applications/Cartes du Ciel/varobs.app",
        "varobs",
        "skychart",
        "quarantined",
        config.PROFILE_CONFIG_VERSION,
    ]
    # Gatekeeper's verdict on the quarantined app is recorded before anything opens it
    spctl = next(i for i, c in enumerate(w.remote) if c[0] == "/usr/sbin/spctl" and app in c)
    start = next(i for i, c in enumerate(w.remote) if c[2:3] == [native_gui.START_SCRIPT])
    assert spctl < start


@pytest.mark.parametrize(
    "overrides,failing",
    [
        (
            {"/usr/sbin/spctl": (3, "", "x: rejected\nsource=Unnotarized Developer ID\n")},
            "gatekeeper.assess_dmg",
        ),
        (
            {"/usr/bin/xattr -p com.apple.quarantine": (1, "", "No such xattr")},
            "quarantine.present",
        ),
        ({"/usr/bin/open -n": (1, "did not start within 180s\n", "")}, "launch.skychart"),
    ],
)
def test_vm_final_test_failures(
    tmp_path: Path, overrides: dict[str, tuple[int, str, str]], failing: str
) -> None:
    report, *_ = _vm_final_test(tmp_path, overrides=overrides)
    assert {c["name"]: c["result"] for c in report["checks"]}[failing] == "fail"


def test_vm_final_test_detects_developer_tools(tmp_path: Path, repo_root: Path) -> None:
    from cartes import nativetest

    report, *_ = _vm_final_test(
        tmp_path, overrides={"developer-tools-probe": (0, "/usr/local/bin/fpc\n", "")}
    )
    assert report["operator_toolchain_present"] is True
    path = tmp_path / "final.json"
    path.write_text(json.dumps(report))
    with pytest.raises(IntegrityError, match="without the development toolchain"):
        nativetest.import_report(
            path, repo_root, kind="final", subject_sha256=report["subject_sha256"], arch="arm64"
        )


def test_vm_final_test_rejects_changed_dmg(tmp_path: Path) -> None:
    with pytest.raises(IntegrityError, match="DMG changed"):
        _vm_final_test(
            tmp_path,
            file_hashes={
                str(vm.GUEST_HOME / "Downloads/cartes-du-ciel-4.3-5054-c1-macos-arm64.dmg"): "0"
                * 64
            },
        )


def test_verify_without_report_needs_vm_backend(repo_root: Path, tmp_path: Path) -> None:
    from cartes import stages

    env = {
        "CARTES_STATE_ROOT": str(tmp_path / "s"),
        "CARTES_SIGN_ROOT": str(tmp_path / "w"),
        "CARTES_SIGN_IDENTITY": "D" * 40,
        "CARTES_TEAM_ID": "W7EJE9LZ23",
    }
    with pytest.raises(ConfigError, match="--report"):
        stages.verify_stage(stages.Context(repo_root, FakeRunner(), env, "4.3-5054-c1"), None)


def test_build_collects_required_maps(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path)
    result = _build(world, tmp_path, repo_root)
    assert sorted(p.name for p in result.link_maps.rglob("*.map")) == sorted(linkmap.REQUIRED)
    assert any("linkmaps" in " ".join(c) for c in world.remote)


def test_build_refuses_missing_map_archive(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path, candidate_tar=_candidate_tar(maps=False))
    with pytest.raises(IntegrityError, match="link maps"):
        _build(world, tmp_path, repo_root)
    assert not any(n.startswith(vm.BUILD_PREFIX) for n in world.vms)


def test_build_rejects_missing_native_https_results(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path, candidate_tar=_candidate_tar(https_evidence=False))
    with pytest.raises(IntegrityError, match="HTTPS"):
        _build(world, tmp_path, repo_root)


@pytest.mark.parametrize("crash", [False, True])
def test_branded_candidate_launch_paths_and_crash_detection(tmp_path: Path, crash: bool) -> None:
    from cartes import branding
    from tests.branding_fixtures import upstream_distribution, write_source

    identity = branding.load(write_source(tmp_path / "source"))
    candidate = upstream_distribution(tmp_path / "product")
    branding.apply_to_distribution(candidate, identity)
    world = World(
        tmp_path,
        vms={"cartes-golden-0123456789abcdef": {}},
        overrides={"DiagnosticReports": (0, "/x/observatory-2026-11-10.ips\n", "")}
        if crash
        else {},
    )
    host, *_ = _host(world, tmp_path)
    report = vm.candidate_test(
        host, _golden(), "4.3-5054-c1", candidate, "c" * 64, gui=False, identity=identity
    )
    results = {check["name"]: check["result"] for check in report["checks"]}
    assert results["launch.skychart"] == "pass"
    assert results["no_crash_report"] == ("fail" if crash else "pass")
    launch = next(command for command in world.remote if vm.LAUNCH_SCRIPT in command)
    assert launch[-4:] == [
        str(vm.GUEST_TEST / candidate.name / identity.applications[0].bundle_name),
        "observatory",
        "20",
        "30",
    ]
    assert any(command[-3:] == ["/usr/bin/pkill", "-x", "observatory"] for command in world.remote)


def test_vm_build_rejects_missing_required_profile_driver(tmp_path: Path, repo_root: Path) -> None:
    world, _, _ = _build_world(tmp_path, candidate_tar=_candidate_tar(profile_driver=False))
    with pytest.raises(IntegrityError, match="profile import driver"):
        _build(world, tmp_path, repo_root)


def test_final_vm_uses_canonical_product_bundle_and_processes(tmp_path: Path) -> None:
    from cartes import branding
    from tests.branding_fixtures import write_source

    identity = branding.load(write_source(tmp_path / "identity"))
    report, world, _, _ = _vm_final_test(tmp_path, identity=identity)
    assert {row["name"]: row["result"] for row in report["checks"]}["launch.skychart"] == "pass"
    assert any(
        "/Applications/Example Observatory/Example Observatory.app" in row for row in world.raw
    )
    assert any("/usr/bin/pkill -x observatory" in " ".join(row) for row in world.remote)
    assert not any("/Applications/Cartes du Ciel/" in row for row in world.raw)
