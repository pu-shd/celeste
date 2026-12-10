"""Disposable macOS virtual machines for building (CARTES_BUILD_BACKEND=vm).

Upstream build code runs only inside a VM that has no access to the operator's Mac: no
shared directories, no Keychain, no credentials, no passwordless sudo. The pieces:

* Tart (pinned release, hash and Developer ID Team verified) manages the VMs. Its state
  lives under CARTES_VM_ROOT, separate from the operator's own Tart VMs.
* A golden image is created from Apple's IPSW (hash from Apple's catalog) with macOS 27
  guest provisioning (account + SSH, no Setup Assistant), then provisioned over SSH with
  Command Line Tools, Homebrew (pinned pkg), Free Pascal, and the pinned Lazarus. Its name
  is derived from every provisioning input, so changing an input creates a new image.
* Each build boots a throwaway clone, verifies the guest boundary, copies the prepared
  build input in, builds, hashes the result, copies it out, extracts it with the strict
  archive checks, and deletes the clone.

Everything goes through Runner/Launcher so the whole flow is testable without a VM.
"""

from __future__ import annotations

import hashlib
import json
import logging
import re
import secrets
import shlex
import shutil
import string
import subprocess
import tarfile
import tempfile
import time
import urllib.request
from collections.abc import Callable, Iterator, Mapping, Sequence
from contextlib import contextmanager
from dataclasses import asdict, dataclass, field, replace
from pathlib import Path
from typing import Any, Protocol

from cartes import appbundle, archives, branding, fetch, gatekeeper, nativeui
from cartes.boundary import Check
from cartes.build import DIST_DIR_NAME, BuildPaths, build_lazarus, build_skychart, collect_link_maps
from cartes.errors import CartesError, CommandError, ConfigError, IntegrityError
from cartes.executor import env_args, sha256
from cartes.fsutil import atomic_write_json, load_json, sha256_file
from cartes.linkmap import REQUIRED as REQUIRED_LINK_MAPS
from cartes.locks import ToolchainArch, UpstreamLock, VMSpec
from cartes.runner import Runner
from cartes.toolchain import TOOL_PATH, Toolchain, check_supported, detect

log = logging.getLogger(__name__)

PROVISION_REVISION = 3  # bump when vm/provision.sh or the provisioning flow changes
GUEST_USER = "cartes"
GUEST_HOME = Path("/Users") / GUEST_USER
GUEST_INBOX = GUEST_HOME / "inbox"
GUEST_PROVISION = GUEST_HOME / "cartes-provision"
GOLDEN_PREFIX = "cartes-golden-"
CLEAN_PREFIX = "cartes-clean-"
CLEAN_REVISION = 1
BUILD_PREFIX = "cartes-build-"
PROVISION_PREFIX = "cartes-provision-"
SHARED_FOLDERS = "/Volumes/My Shared Files"
IPV4_RE = re.compile(r"^(?:(?:25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(?:25[0-5]|2[0-4]\d|1?\d?\d)$")
NAME_RE = re.compile(r"^cartes-[a-z]+-[A-Za-z0-9_.-]+$")
SSH = "/usr/bin/ssh"
SCP = "/usr/bin/scp"


# --------------------------------------------------------------------------- settings


@dataclass(frozen=True)
class VMPaths:
    """Host-side VM state under CARTES_VM_ROOT (owned by the operator)."""

    root: Path

    @property
    def tools(self) -> Path:
        return self.root / "tools"

    @property
    def cache(self) -> Path:
        return self.root / "cache"

    @property
    def tart_home(self) -> Path:
        return self.root / "tart"

    @property
    def ssh_dir(self) -> Path:
        return self.root / "ssh"

    @property
    def key(self) -> Path:
        return self.ssh_dir / "id_ed25519"

    @property
    def known_hosts(self) -> Path:
        return self.ssh_dir / "known_hosts"

    @property
    def password(self) -> Path:
        return self.ssh_dir / "guest-password"

    @property
    def askpass(self) -> Path:
        return self.ssh_dir / "askpass"

    @property
    def logs(self) -> Path:
        return self.root / "logs"

    def golden_meta(self, name: str) -> Path:
        return self.root / "golden" / f"{name}.json"

    def tart_app(self, version: str) -> Path:
        return self.tools / f"tart-{version}" / "tart.app"


@dataclass(frozen=True)
class Resources:
    cpus: int
    memory_gb: int


@dataclass
class Clock:
    sleep: Callable[[float], None] = time.sleep
    monotonic: Callable[[], float] = time.monotonic


def golden_key(spec: VMSpec, tc_lock: ToolchainArch, script: bytes) -> str:
    material = {
        "spec": asdict(spec),
        "lazarus": tc_lock.lazarus_commit,
        "fpc": tc_lock.fpc_version,
        "fpc_commit": tc_lock.fpc_commit,
        "native_build_revision": tc_lock.native_build_revision,
        "script": hashlib.sha256(script).hexdigest(),
        "revision": PROVISION_REVISION,
    }
    return hashlib.sha256(json.dumps(material, sort_keys=True).encode()).hexdigest()[:16]


def _check_name(name: str) -> str:
    if not NAME_RE.fullmatch(name):
        raise ConfigError(f"refusing to manage VM with unexpected name {name!r}")
    return name


# --------------------------------------------------------------------------- downloads


def download_verified(
    url: str, dest: Path, *, algorithm: str, digest: str, timeout: float = 120
) -> Path:
    """HTTPS download with resume (Range) and hash verification. Reuses a verified file."""
    if not url.startswith("https://"):
        raise IntegrityError(f"refusing non-HTTPS download {url}")
    if dest.is_file() and _file_digest(dest, algorithm) == digest:
        return dest
    dest.parent.mkdir(parents=True, exist_ok=True)
    partial = dest.with_name(dest.name + ".partial")
    offset = partial.stat().st_size if partial.is_file() else 0
    headers = {"User-Agent": "cartes-release-tooling"}
    if offset:
        headers["Range"] = f"bytes={offset}-"
    req = urllib.request.Request(url, headers=headers)  # noqa: S310
    with urllib.request.urlopen(req, timeout=timeout) as resp:  # noqa: S310
        mode = "ab" if offset and resp.status == 206 else "wb"
        with partial.open(mode) as fh:
            while chunk := resp.read(1 << 22):
                fh.write(chunk)
    actual = _file_digest(partial, algorithm)
    if actual != digest:
        partial.unlink()
        raise IntegrityError(
            f"{algorithm} mismatch for {url}\n  expected {digest}\n  actual   {actual}"
        )
    partial.replace(dest)
    return dest


def _file_digest(path: Path, algorithm: str) -> str:
    h = hashlib.new(algorithm)
    with path.open("rb") as fh:
        while chunk := fh.read(1 << 22):
            h.update(chunk)
    return h.hexdigest()


def ensure_tart(runner: Runner, spec: VMSpec, paths: VMPaths) -> Path:
    """Install the pinned Tart release under CARTES_VM_ROOT and verify its signature."""
    app = paths.tart_app(spec.tart_version)
    if not app.is_dir():
        tarball = archives.download(
            spec.tart_url, paths.cache / f"tart-{spec.tart_version}.tar.gz", spec.tart_sha256
        )
        staging = app.parent.with_name(app.parent.name + ".partial")
        if staging.exists():
            shutil.rmtree(staging)
        archives.safe_extract(tarball, staging, spec.tart_sha256)
        if not (staging / "tart.app").is_dir():
            raise IntegrityError(f"{spec.tart_url} does not contain tart.app")
        staging.replace(app.parent)
    _verify_tart(runner, app, spec)
    return app / "Contents" / "MacOS" / "tart"


def _verify_tart(runner: Runner, app: Path, spec: VMSpec) -> None:
    runner.run(["/usr/bin/codesign", "--verify", "--strict", str(app)])
    info = runner.run(["/usr/bin/codesign", "-dv", "--verbose=2", str(app)]).stderr
    if f"TeamIdentifier={spec.tart_team_id}" not in info.splitlines():
        raise IntegrityError(f"{app} is not signed by Team {spec.tart_team_id}")
    check = gatekeeper.assess(runner, app, kind="execute")
    if check.result != "pass":
        raise IntegrityError(f"Gatekeeper rejects {app}: {check.detail}")


def ensure_ipsw(spec: VMSpec, paths: VMPaths) -> Path:
    name = spec.ipsw_url.rsplit("/", 1)[-1]
    return download_verified(
        spec.ipsw_url, paths.cache / name, algorithm="sha1", digest=spec.ipsw_sha1, timeout=300
    )


def ensure_homebrew_pkg(runner: Runner, spec: VMSpec, paths: VMPaths) -> Path:
    pkg = archives.download(
        spec.homebrew_url,
        paths.cache / f"Homebrew-{spec.homebrew_version}.pkg",
        spec.homebrew_sha256,
    )
    sig = runner.run(["/usr/sbin/pkgutil", "--check-signature", str(pkg)]).stdout
    for needle in (
        "signed by a developer certificate issued by Apple for distribution",
        "Notarization: trusted by the Apple notary service",
    ):
        if needle not in sig:
            raise IntegrityError(f"{pkg.name}: signature check lacks {needle!r}")
    return pkg


def ensure_lazarus_snapshot(runner: Runner, tc_lock: ToolchainArch, paths: VMPaths) -> Path:
    out = paths.cache / f"lazarus-{tc_lock.lazarus_commit}.tar.gz"
    if out.is_file():
        return out
    out.parent.mkdir(parents=True, exist_ok=True)
    src = tc_lock.lazarus_source()
    tree = paths.cache / "src" / "lazarus"
    fetch.fetch_git(runner, src, tree)
    fetch.git_snapshot(runner, tree, src.commit, f"lazarus-{src.commit[:12]}", out)
    return out


def ensure_fpc_snapshot(runner: Runner, tc_lock: ToolchainArch, paths: VMPaths) -> Path:
    """Fetch the locked compiler source by commit (fetch only) and snapshot it."""
    src = tc_lock.fpc_source()
    if src is None:
        raise ConfigError("toolchain.lock.json does not pin an FPC source commit")
    out = paths.cache / f"fpc-{src.commit}.tar.gz"
    if out.is_file():
        return out
    out.parent.mkdir(parents=True, exist_ok=True)
    tree = paths.cache / "src" / "fpc"
    # The ref is a maintenance branch that keeps moving; the commit hash is the pin.
    fetch.fetch_git(runner, src, tree, check_remote_ref=False)
    fetch.verify_license_files(src, tree)
    fetch.git_snapshot(runner, tree, src.commit, f"fpc-{src.commit[:12]}", out)
    return out


def ensure_ssh_material(runner: Runner, paths: VMPaths) -> None:
    """Dedicated key and guest password; useful only for reaching these local VMs."""
    paths.ssh_dir.mkdir(parents=True, exist_ok=True)
    paths.ssh_dir.chmod(0o700)
    if not paths.key.is_file():
        runner.run(
            [
                "/usr/bin/ssh-keygen",
                "-q",
                "-t",
                "ed25519",
                "-N",
                "",
                "-C",
                "cartes-build-vm",
                "-f",
                str(paths.key),
            ]
        )
    if not paths.password.is_file():
        alphabet = string.ascii_letters + string.digits
        paths.password.touch(mode=0o600)
        paths.password.write_text("".join(secrets.choice(alphabet) for _ in range(32)) + "\n")
    paths.password.chmod(0o600)
    paths.askpass.write_text('#!/bin/sh\nexec /bin/cat -- "$CARTES_VM_PASSWORD_FILE"\n')
    paths.askpass.chmod(0o700)


def forget_host_key(runner: Runner, paths: VMPaths, alias: str) -> None:
    """A new golden image has new host keys; drop any key pinned for its alias."""
    if paths.known_hosts.is_file():
        runner.run(
            ["/usr/bin/ssh-keygen", "-q", "-R", alias, "-f", str(paths.known_hosts)], check=False
        )


# --------------------------------------------------------------------------- tart


class Process(Protocol):
    def poll(self) -> int | None: ...

    def terminate(self) -> None: ...

    def wait(self, timeout: float | None = None) -> int: ...


class Launcher(Protocol):
    def start(self, argv: Sequence[str], env: Mapping[str, str], log_path: Path) -> Process: ...


class PopenLauncher:
    """Starts `tart run` in the background. argv is not logged (it may hold the guest
    password during first-boot provisioning)."""

    def start(self, argv: Sequence[str], env: Mapping[str, str], log_path: Path) -> Process:
        log_path.parent.mkdir(parents=True, exist_ok=True)
        with log_path.open("ab") as fh:
            return subprocess.Popen(
                list(argv),
                env=dict(env),
                stdin=subprocess.DEVNULL,
                stdout=fh,
                stderr=subprocess.STDOUT,
                start_new_session=True,
            )


@dataclass(frozen=True)
class Tart:
    runner: Runner
    binary: Path
    paths: VMPaths

    @property
    def env(self) -> dict[str, str]:
        return {
            "HOME": str(Path.home()),
            "PATH": "/usr/bin:/bin:/usr/sbin:/sbin",
            "TART_HOME": str(self.paths.tart_home),
            "TART_NO_AUTO_PRUNE": "1",
        }

    def _run(self, *args: str, check: bool = True, timeout: float | None = None) -> str:
        return self.runner.run(
            [str(self.binary), *args], env=self.env, check=check, timeout=timeout
        ).stdout

    def vms(self) -> dict[str, dict[str, Any]]:
        raw = self._run("list", "--source", "local", "--format", "json")
        try:
            items = json.loads(raw or "[]")
        except json.JSONDecodeError as exc:
            raise IntegrityError(f"cannot parse tart list output: {raw[:120]!r}") from exc
        return {str(i["Name"]): i for i in items if isinstance(i, dict) and "Name" in i}

    def create(self, name: str, ipsw: Path, disk_gb: int) -> None:
        self._run(
            "create",
            "--from-ipsw",
            str(ipsw),
            "--disk-size",
            str(disk_gb),
            "--disk-format",
            "asif",
            _check_name(name),
            timeout=3600,
        )

    def clone(self, source: str, name: str) -> None:
        self._run("clone", _check_name(source), _check_name(name))

    def configure(
        self, name: str, res: Resources, *, random_mac: bool, display: str | None = None
    ) -> None:
        args = ["set", _check_name(name), "--cpu", str(res.cpus)]
        args += ["--memory", str(res.memory_gb * 1024)]
        if random_mac:
            args.append("--random-mac")
        if display is not None:
            if not re.fullmatch(r"[0-9]{3,4}x[0-9]{3,4}", display):
                raise ConfigError(f"invalid display size {display!r}")
            args += ["--display", display]
        self._run(*args)

    def ip(self, name: str, wait: int) -> str:
        out = self._run("ip", "--wait", str(wait), _check_name(name), timeout=wait + 30).strip()
        if not IPV4_RE.fullmatch(out):
            raise IntegrityError(f"tart ip returned an unexpected address: {out[:40]!r}")
        return out

    def stop(self, name: str) -> None:
        self._run("stop", "--timeout", "60", _check_name(name), check=False, timeout=120)

    def delete(self, name: str) -> None:
        self._run("delete", _check_name(name))

    def rename(self, old: str, new: str) -> None:
        self._run("rename", _check_name(old), _check_name(new))

    def run_argv(
        self,
        name: str,
        provisioning: str | None = None,
        *,
        graphics: bool = False,
        vnc: bool = False,
    ) -> list[str]:
        # Never --dir (no host shares) and never bridged networking. With vnc the display
        # is served by Virtualization.framework's VNC server on the host loopback instead
        # of a window, so the automated GUI checks can read and drive it.
        argv = [str(self.binary), "run", "--no-audio"]
        if vnc:
            argv += ["--no-graphics", "--vnc-experimental"]
        elif not graphics:
            argv.append("--no-graphics")
        if provisioning is not None:
            argv.append(f"--provisioning-opts={provisioning}")
        return [*argv, _check_name(name)]


def provisioning_opts(password: str) -> str:
    if not re.fullmatch(r"[A-Za-z0-9]{16,64}", password):
        raise ConfigError("guest password must be 16-64 alphanumeric characters")
    return ",".join(
        [
            "fullName=Cartes Build",
            f"username={GUEST_USER}",
            f"password={password}",
            "logsInAutomatically=true",
            "enablesRemoteLogin=true",
        ]
    )


# --------------------------------------------------------------------------- guest


@dataclass(frozen=True)
class Guest:
    """SSH access to a running VM. Also an Executor for cartes.build and detect()."""

    ip: str
    paths: VMPaths
    host_key_alias: str
    name: str
    password_auth: bool = False
    vnc_url: str | None = None

    def __post_init__(self) -> None:
        if not IPV4_RE.fullmatch(self.ip):
            raise IntegrityError(f"invalid guest address {self.ip!r}")

    @property
    def label(self) -> str:
        return f"vm:{self.name}"

    def _opts(self) -> list[str]:
        opts = {
            "UserKnownHostsFile": str(self.paths.known_hosts),
            "GlobalKnownHostsFile": "/dev/null",
            "HostKeyAlias": self.host_key_alias,
            "ForwardAgent": "no",
            "ForwardX11": "no",
            "ClearAllForwardings": "yes",
            "PermitLocalCommand": "no",
            "ConnectTimeout": "10",
            "ServerAliveInterval": "30",
            "ServerAliveCountMax": "10",
            "LogLevel": "ERROR",
        }
        if self.password_auth:
            opts |= {
                "BatchMode": "no",
                "PubkeyAuthentication": "no",
                "PreferredAuthentications": "keyboard-interactive,password",
                "NumberOfPasswordPrompts": "1",
                "StrictHostKeyChecking": "accept-new",
            }
        else:
            opts |= {
                "BatchMode": "yes",
                "IdentitiesOnly": "yes",
                "PasswordAuthentication": "no",
                "KbdInteractiveAuthentication": "no",
                "StrictHostKeyChecking": "yes",
            }
        args = ["-F", "/dev/null"]
        if not self.password_auth:
            args += ["-i", str(self.paths.key)]
        for k, v in opts.items():
            args += ["-o", f"{k}={v}"]
        return args

    def _client_env(self) -> list[str]:
        # The operator's agent socket never reaches ssh; askpass only in password mode.
        env = ["/usr/bin/env", "-u", "SSH_AUTH_SOCK"]
        if self.password_auth:
            env += [
                f"SSH_ASKPASS={self.paths.askpass}",
                "SSH_ASKPASS_REQUIRE=force",
                "DISPLAY=cartes",
                f"CARTES_VM_PASSWORD_FILE={self.paths.password}",
            ]
        return env

    def command(
        self, argv: Sequence[str], env: Mapping[str, str] | None = None, *, stdin: bool = False
    ) -> list[str]:
        base = {
            "HOME": str(GUEST_HOME),
            "USER": GUEST_USER,
            "LOGNAME": GUEST_USER,
            "PATH": TOOL_PATH,
            "LANG": "C",
            "LC_ALL": "C",
        }
        remote = shlex.join(["/usr/bin/env", "-i", *env_args({**base, **(env or {})}), *argv])
        return [
            *self._client_env(),
            SSH,
            *([] if stdin else ["-n"]),
            *self._opts(),
            f"{GUEST_USER}@{self.ip}",
            "--",
            remote,
        ]

    def put(self, runner: Runner, local: Path, remote: Path) -> None:
        runner.run(
            [
                *self._client_env(),
                SCP,
                "-q",
                *self._opts(),
                str(local),
                f"{GUEST_USER}@{self.ip}:{remote}",
            ],
            timeout=3600,
        )

    def get(self, runner: Runner, remote: Path, local: Path) -> None:
        local.parent.mkdir(parents=True, exist_ok=True)
        runner.run(
            [
                *self._client_env(),
                SCP,
                "-q",
                *self._opts(),
                f"{GUEST_USER}@{self.ip}:{remote}",
                str(local),
            ],
            timeout=3600,
        )

    def with_key(self) -> Guest:
        return Guest(self.ip, self.paths, self.host_key_alias, self.name, password_auth=False)


def wait_for_ssh(runner: Runner, guest: Guest, clock: Clock, timeout: float) -> None:
    deadline = clock.monotonic() + timeout
    last = ""
    while True:
        try:
            res = runner.run(guest.command(["/usr/bin/true"]), check=False, timeout=60)
            if res.returncode == 0:
                return
            last = (res.stderr or "").strip()[-200:]
        except subprocess.TimeoutExpired:
            last = "ssh timed out"
        if clock.monotonic() >= deadline:
            raise CartesError(f"VM {guest.name} did not accept SSH within {timeout:.0f}s: {last}")
        clock.sleep(10)


@dataclass
class VMHost:
    """Everything needed to drive VMs on this Mac."""

    runner: Runner
    tart: Tart
    paths: VMPaths
    resources: Resources
    launcher: Launcher = field(default_factory=PopenLauncher)
    clock: Clock = field(default_factory=Clock)


def _await_power_off(host: VMHost, name: str, proc: Process, timeout: float) -> None:
    deadline = host.clock.monotonic() + timeout
    while proc.poll() is None:
        if host.clock.monotonic() >= deadline:
            raise CartesError(f"VM {name} did not shut down within {timeout:.0f}s")
        host.clock.sleep(5)


VNC_ANNOUNCEMENT = re.compile(r"VNC server is running at (vnc://\S+)")


def wait_for_vnc(log_path: Path, clock: Clock, timeout: float) -> str:
    """Read the loopback VNC address that `tart run --vnc-experimental` prints."""
    from cartes.vnc import parse_url

    deadline = clock.monotonic() + timeout
    while True:
        text = log_path.read_text(errors="replace") if log_path.exists() else ""
        match = VNC_ANNOUNCEMENT.search(text)
        if match:
            parse_url(match.group(1))
            return match.group(1)
        if clock.monotonic() >= deadline:
            raise CartesError(f"tart did not announce its VNC server; see {log_path}")
        clock.sleep(1)


def _stop(host: VMHost, name: str, proc: Process) -> None:
    if proc.poll() is None:
        host.tart.stop(name)
    try:
        proc.wait(timeout=120)
    except subprocess.TimeoutExpired:
        proc.terminate()
        proc.wait(timeout=30)


@contextmanager
def running(
    host: VMHost,
    name: str,
    *,
    alias: str,
    log_path: Path,
    provisioning: str | None = None,
    boot_timeout: float = 600,
    expect_power_off: bool = False,
    graphics: bool = False,
    vnc: bool = False,
) -> Iterator[Guest]:
    """Boot a VM, wait for SSH, yield a Guest, and always shut the VM down.

    With expect_power_off the guest is expected to shut itself down at the end of the
    block; the VM must stop on its own (no forced power-off) or the block fails. With
    vnc the Guest carries the loopback VNC address tart announced in its log.
    """
    argv = host.tart.run_argv(name, provisioning, graphics=graphics, vnc=vnc)
    if any(a.startswith(("--dir", "--net-bridged")) for a in argv):
        raise IntegrityError("build VMs must not share host directories or bridge networks")
    proc = host.launcher.start(argv, host.tart.env, log_path)
    try:
        host.clock.sleep(5)
        if proc.poll() is not None:
            raise CartesError(f"tart run exited immediately; see {log_path}")
        ip = host.tart.ip(name, wait=int(boot_timeout))
        guest = Guest(ip, host.paths, alias, name, password_auth=provisioning is not None)
        wait_for_ssh(host.runner, guest, host.clock, boot_timeout)
        if vnc:
            guest = replace(guest, vnc_url=wait_for_vnc(log_path, host.clock, boot_timeout))
        yield guest
        if expect_power_off:
            _await_power_off(host, name, proc, 600)
    finally:
        _stop(host, name, proc)


# --------------------------------------------------------------------------- boundary


def guest_checks(
    runner: Runner, guest: Guest, run_argv: Sequence[str], notary_profile: str | None = None
) -> list[Check]:
    """Positive evidence that the build VM cannot reach operator credentials."""
    checks: list[Check] = []

    def run(argv: list[str]) -> tuple[int, str, str]:
        res = runner.run(guest.command(argv), check=False, timeout=120)
        return res.returncode, res.stdout.strip(), res.stderr.strip()

    shares = [a for a in run_argv if a.startswith(("--dir", "--net-bridged"))]
    checks.append(
        Check(
            "no_host_shares",
            "fail" if shares else "pass",
            ", ".join(shares) or "tart run without --dir or bridged networking",
        )
    )
    rc, out, _ = run(["/usr/sbin/sysctl", "-n", "kern.hv_vmm_present"])
    checks.append(
        Check(
            "virtual_machine",
            "pass" if rc == 0 and out == "1" else "fail",
            "kern.hv_vmm_present=1" if out == "1" else f"not a VM guest ({out!r})",
        )
    )
    rc, out, _ = run(["/usr/bin/id", "-un"])
    checks.append(
        Check(
            "guest_account",
            "pass" if rc == 0 and out == GUEST_USER else "fail",
            out or "id failed",
        )
    )
    rc, _, err = run(["/bin/ls", "-d", SHARED_FOLDERS])
    checks.append(
        Check(
            "no_shared_folders",
            "pass" if rc != 0 and "No such file" in err else "fail",
            "no shared folder mount" if rc != 0 else f"{SHARED_FOLDERS} exists",
        )
    )
    rc, _, _ = run(["/usr/bin/sudo", "-n", "/usr/bin/true"])
    checks.append(
        Check(
            "no_passwordless_sudo",
            "pass" if rc != 0 else "fail",
            "sudo -n denied" if rc != 0 else "build account has passwordless sudo",
        )
    )
    rc, out, _ = run(["/usr/bin/security", "find-identity", "-v", "-p", "codesigning"])
    m = re.search(r"(\d+) valid identities found", out)
    checks.append(
        Check(
            "no_signing_identities",
            "pass" if m and m.group(1) == "0" else "fail",
            "0 valid identities" if m and m.group(1) == "0" else "identities visible or unknown",
        )
    )
    probe = (
        'for p in "$HOME/.config/gh" "$HOME/.appstoreconnect" "$HOME/.netrc" '
        '"$HOME/.gitconfig" "$HOME/.git-credentials"; do [ ! -e "$p" ] || echo "$p"; done; '
        '/bin/ls -A "$HOME/.ssh"'
    )
    rc, out, _ = run(["/bin/sh", "-c", probe])
    found = [line for line in out.splitlines() if line and line != "authorized_keys"]
    checks.append(
        Check(
            "no_credentials",
            "pass" if rc == 0 and not found else "fail",
            "no credential files" if rc == 0 and not found else ", ".join(found) or "probe failed",
        )
    )
    if notary_profile:
        rc, _, _ = run(
            ["/usr/bin/xcrun", "notarytool", "history", "--keychain-profile", notary_profile]
        )
        checks.append(
            Check(
                "no_notary_profile",
                "pass" if rc != 0 else "fail",
                "profile unavailable" if rc != 0 else "notary profile usable in VM",
            )
        )
    return checks


# --------------------------------------------------------------------------- golden image


@dataclass(frozen=True)
class Golden:
    name: str
    toolchain: dict[str, str]
    lazarus_dir: str
    created: str

    def as_dict(self) -> dict[str, Any]:
        return asdict(self)


def golden_name(spec: VMSpec, tc_lock: ToolchainArch, repo_root: Path) -> str:
    script = (repo_root / "vm" / "provision.sh").read_bytes()
    return GOLDEN_PREFIX + golden_key(spec, tc_lock, script)


def find_golden(host: VMHost, name: str) -> Golden | None:
    meta = host.paths.golden_meta(name)
    if name in host.tart.vms() and meta.is_file():
        raw = load_json(meta)
        return Golden(raw["name"], raw["toolchain"], raw["lazarus_dir"], raw["created"])
    return None


def ensure_golden(
    host: VMHost,
    spec: VMSpec,
    tc_lock: ToolchainArch,
    repo_root: Path,
    *,
    force: bool = False,
    keep_failed: bool = False,
) -> Golden:
    """Return the golden build image for the current inputs, creating it if needed."""
    name = golden_name(spec, tc_lock, repo_root)
    existing = find_golden(host, name)
    if existing and not force:
        return existing
    runner, paths = host.runner, host.paths
    brew_pkg = ensure_homebrew_pkg(runner, spec, paths)
    laz_snapshot = ensure_lazarus_snapshot(runner, tc_lock, paths)
    fpc_snapshot = ensure_fpc_snapshot(runner, tc_lock, paths) if tc_lock.fpc_source() else None

    def work(guest: Guest, log_path: Path) -> tuple[dict[str, str], str]:
        tc, lazdir = _provision(
            runner, guest, repo_root, tc_lock, brew_pkg, laz_snapshot, fpc_snapshot, log_path
        )
        return tc.as_dict(), str(lazdir)

    tmp = PROVISION_PREFIX + name.removeprefix(GOLDEN_PREFIX)
    return _provision_image(host, spec, name, tmp, work, keep_failed=keep_failed)


def clean_name(spec: VMSpec, repo_root: Path) -> str:
    """The clean test image depends only on macOS and the provisioning script."""
    material = {
        "ipsw": [spec.ipsw_url, spec.ipsw_sha1],
        "disk_gb": spec.disk_gb,
        "script": hashlib.sha256((repo_root / "vm" / "provision.sh").read_bytes()).hexdigest(),
        "revision": CLEAN_REVISION,
    }
    key = hashlib.sha256(json.dumps(material, sort_keys=True).encode()).hexdigest()[:16]
    return CLEAN_PREFIX + key


def ensure_clean(
    host: VMHost, spec: VMSpec, repo_root: Path, *, force: bool = False, keep_failed: bool = False
) -> Golden:
    """A macOS image with only the test account and SSH: no developer tools, like a
    customer's Mac. Used for the final (quarantined, notarized) test."""
    name = clean_name(spec, repo_root)
    existing = find_golden(host, name)
    if existing and not force:
        return existing
    runner = host.runner

    def work(guest: Guest, log_path: Path) -> tuple[dict[str, str], str]:
        runner.run(guest.command(["/bin/mkdir", "-p", str(GUEST_PROVISION)]))
        script = GUEST_PROVISION / "provision.sh"
        guest.put(runner, repo_root / "vm" / "provision.sh", script)
        _finish(runner, guest, script, log_path)
        return {}, ""

    tmp = PROVISION_PREFIX + "clean-" + name.removeprefix(CLEAN_PREFIX)
    return _provision_image(host, spec, name, tmp, work, keep_failed=keep_failed)


def _provision_image(
    host: VMHost,
    spec: VMSpec,
    name: str,
    tmp: str,
    work: Callable[[Guest, Path], tuple[dict[str, str], str]],
    *,
    keep_failed: bool,
) -> Golden:
    """Create a VM from the IPSW, provision its account, run work(), seal, verify."""
    vms = host.tart.vms()
    if name in vms:
        host.tart.delete(name)  # incomplete (no metadata) or forced
    if tmp in vms:
        host.tart.delete(tmp)
    runner, paths = host.runner, host.paths
    ipsw = ensure_ipsw(spec, paths)
    ensure_ssh_material(runner, paths)
    forget_host_key(runner, paths, name)
    password = paths.password.read_text().strip()
    log_path = paths.logs / f"{tmp}.log"
    log_path.parent.mkdir(parents=True, exist_ok=True)
    host.tart.create(tmp, ipsw, spec.disk_gb)
    host.tart.configure(tmp, host.resources, random_mac=False)
    try:
        with running(
            host,
            tmp,
            alias=name,
            log_path=log_path,
            provisioning=provisioning_opts(password),
            boot_timeout=1800,
            expect_power_off=True,
        ) as pw_guest:
            _bootstrap(runner, pw_guest, paths)
            guest = pw_guest.with_key()
            wait_for_ssh(runner, guest, host.clock, 120)
            toolchain, lazdir = work(guest, log_path)
        golden = Golden(name, toolchain, lazdir, time.strftime("%Y-%m-%dT%H:%M:%SZ"))
        host.tart.rename(tmp, name)
    except BaseException:
        if not keep_failed and tmp in host.tart.vms():
            host.tart.delete(tmp)
        raise
    _verify_sealed(host, golden, keep_failed=keep_failed)
    atomic_write_json(paths.golden_meta(name), golden.as_dict())
    return golden


def _verify_sealed(host: VMHost, golden: Golden, *, keep_failed: bool) -> None:
    """Boot a clone of the new image and require every boundary check to pass."""
    try:
        checks = check_boundary(host, golden, "seal-check", None)
        failed = [c for c in checks if c.result != "pass"]
        if failed:
            raise CartesError(
                f"golden image {golden.name} failed its boundary check: "
                + "; ".join(f"{c.name}: {c.detail}" for c in failed)
            )
    except BaseException:
        if not keep_failed and golden.name in host.tart.vms():
            host.tart.delete(golden.name)
        raise


def _bootstrap(runner: Runner, guest: Guest, paths: VMPaths) -> None:
    """Install the dedicated SSH key and temporary passwordless sudo (password via stdin)."""
    pubkey = paths.key.with_suffix(".pub").read_text().strip()
    if not re.fullmatch(r"ssh-ed25519 [A-Za-z0-9+/=]+ cartes-build-vm", pubkey):
        raise IntegrityError("unexpected SSH public key format")
    runner.run(
        guest.command(
            [
                "/bin/sh",
                "-c",
                'umask 077 && /bin/mkdir -p "$HOME/.ssh" && '
                'printf "%s\\n" "$1" > "$HOME/.ssh/authorized_keys"',
                "sh",
                pubkey,
            ]
        )
    )
    runner.run(
        guest.command(
            [
                "/bin/sh",
                "-c",
                'printf "%s ALL=(ALL) NOPASSWD: ALL\\n" "$1" > "$HOME/cartes-sudoers" && '
                '/usr/sbin/visudo -cf "$HOME/cartes-sudoers" >/dev/null && '
                "/usr/bin/sudo -S -p '' /usr/bin/install -m 0440 -o root -g wheel "
                '"$HOME/cartes-sudoers" /etc/sudoers.d/cartes && /bin/rm "$HOME/cartes-sudoers"',
                "sh",
                GUEST_USER,
            ],
            stdin=True,
        ),
        stdin_path=paths.password,
    )


def _provision(
    runner: Runner,
    guest: Guest,
    repo_root: Path,
    tc_lock: ToolchainArch,
    brew_pkg: Path,
    laz_snapshot: Path,
    fpc_snapshot: Path | None,
    log_path: Path,
) -> tuple[Toolchain, Path]:
    runner.run(guest.command(["/bin/mkdir", "-p", str(GUEST_PROVISION), str(GUEST_INBOX)]))
    script = GUEST_PROVISION / "provision.sh"
    guest_pkg = GUEST_PROVISION / "Homebrew.pkg"
    guest_laz = GUEST_PROVISION / laz_snapshot.name
    guest.put(runner, repo_root / "vm" / "provision.sh", script)
    guest.put(runner, brew_pkg, guest_pkg)
    guest.put(runner, laz_snapshot, guest_laz)
    runner.run(
        guest.command(["/bin/bash", str(script), "toolchain", str(guest_pkg)]),
        stdout_path=log_path,
        timeout=7200,
    )
    if fpc_snapshot is not None:
        guest_fpc = GUEST_PROVISION / fpc_snapshot.name
        guest.put(runner, fpc_snapshot, guest_fpc)
        runner.run(
            guest.command(["/bin/bash", str(script), "fpc", str(guest_fpc)]),
            stdout_path=log_path,
            timeout=7200,
        )
    tc = detect(runner, guest, tc_lock.arch)
    check_supported(tc, tc_lock)
    lazdir = GUEST_HOME / "toolchain" / f"lazarus-{tc_lock.lazarus_commit}"
    build_lazarus(runner, guest, lazdir, tc_lock, guest_laz, tc, log_path)
    _finish(runner, guest, script, log_path)
    return tc, lazdir


def _finish(runner: Runner, guest: Guest, script: Path, log_path: Path) -> None:
    # The guest shuts down at the end of "finish", so SSH may report a dropped connection.
    res = runner.run(
        guest.command(["/bin/bash", str(script), "finish"]), stdout_path=log_path, check=False
    )
    if res.returncode not in (0, 255):
        raise CommandError(res.args, res.returncode, f"see log {log_path}")


# --------------------------------------------------------------------------- build


@dataclass(frozen=True)
class VMBuild:
    toolchain: Toolchain
    checks: list[Check]
    staged: Path
    golden: str
    clone: str
    link_maps: Path
    archive: Path
    native_render_report: Path | None = None
    native_https_report: Path | None = None
    profile_import_driver: Path | None = None
    native_star_report: Path | None = None
    optional_star_driver: Path | None = None


def clone_name(version: str) -> str:
    return f"{BUILD_PREFIX}{version}-{secrets.token_hex(4)}"


@contextmanager
def build_clone(
    host: VMHost,
    golden: Golden,
    version: str,
    *,
    keep: bool = False,
    graphics: bool = False,
    vnc: bool = False,
) -> Iterator[tuple[Guest, list[str]]]:
    name = clone_name(version)
    host.tart.clone(golden.name, name)
    try:
        host.tart.configure(
            name,
            host.resources,
            random_mac=True,
            display="1600x1000" if graphics or vnc else None,
        )
        with running(
            host,
            name,
            alias=golden.name,
            log_path=host.paths.logs / f"{name}.log",
            graphics=graphics,
            vnc=vnc,
        ) as g:
            yield g, host.tart.run_argv(name, graphics=graphics, vnc=vnc)
    finally:
        if keep:
            log.warning("keeping VM %s for inspection; delete it with `cartes vm-clean`", name)
        elif name in host.tart.vms():
            host.tart.delete(name)


def check_boundary(
    host: VMHost, golden: Golden, version: str, notary_profile: str | None
) -> list[Check]:
    with build_clone(host, golden, version) as (guest, argv):
        return guest_checks(host.runner, guest, argv, notary_profile)


def build_in_vm(
    host: VMHost,
    golden: Golden,
    *,
    version: str,
    arch: str,
    upstream: UpstreamLock,
    tc_lock: ToolchainArch,
    build_input: Path,
    host_out: Path,
    log_path: Path,
    notary_profile: str | None = None,
    keep: bool = False,
    https_pins: Path | None = None,
) -> VMBuild:
    runner = host.runner
    with build_clone(host, golden, version, keep=keep) as (guest, argv):
        checks = guest_checks(runner, guest, argv, notary_profile)
        failed = [c for c in checks if c.result != "pass"]
        if failed:
            raise CartesError(
                "build VM boundary not established: "
                + "; ".join(f"{c.name}: {c.detail}" for c in failed)
            )
        tc = detect(runner, guest, arch)
        check_supported(tc, tc_lock)
        if tc.as_dict() != golden.toolchain:
            raise IntegrityError(f"toolchain in {guest.name} differs from golden {golden.name}")
        runner.run(guest.command(["/bin/mkdir", "-p", str(GUEST_INBOX)]))
        guest_input = GUEST_INBOX / "build-input.tar"
        guest.put(runner, build_input, guest_input)
        if sha256(runner, guest, guest_input) != sha256_file(build_input):
            raise IntegrityError("build input changed in transfer to the VM")
        gpaths = BuildPaths(
            GUEST_HOME / "build" / version / arch, GUEST_HOME, GUEST_HOME / "toolchain"
        )
        prefix = build_skychart(
            runner,
            guest,
            gpaths,
            upstream,
            tc_lock,
            guest_input,
            Path(golden.lazarus_dir),
            tc,
            log_path,
        )
        from cartes.xplanet import source_inputs

        renderer_built = source_inputs(upstream)
        from cartes import https_native
        from cartes.native import openssl_source

        https_required = openssl_source(upstream) is not None
        if https_required:
            if https_pins is None:
                raise IntegrityError("native HTTPS source fixture is required")
            https_native.collect(
                runner,
                guest,
                gpaths.src,
                prefix.parent / "native-tests" / "https",
                host_out / "https-working",
                https_pins,
                log_path,
            )
        from cartes import profile_native

        profile_native.collect(runner, guest, gpaths)
        from cartes import star_catalog_native

        star_catalog_native.collect(runner, guest, gpaths)
        from cartes import optional_star_native

        optional_star_native.collect(runner, guest, gpaths)
        maps = collect_link_maps(runner, guest, gpaths)
        guest_tar = GUEST_INBOX / "candidate.tar"
        runner.run(
            guest.command(
                [
                    "/usr/bin/tar",
                    "-cf",
                    str(guest_tar),
                    "-C",
                    str(prefix.parent),
                    prefix.name,
                    maps.name,
                    "native-tests",
                ]
            )
        )
        digest = sha256(runner, guest, guest_tar)
        host_tar = host_out / "candidate.tar"
        guest.get(runner, guest_tar, host_tar)
        staged_root = host_out / "staged"
        if staged_root.exists():
            shutil.rmtree(staged_root)
        archives.safe_extract(host_tar, staged_root, digest)
        staged = staged_root / prefix.name
        if not (staged / "skychart.app").is_dir():
            raise IntegrityError(f"candidate from {guest.name} lacks skychart.app")
        link_maps = staged_root / "linkmaps"
        for name in REQUIRED_LINK_MAPS:
            if len(list(link_maps.rglob(name))) != 1:
                raise IntegrityError(f"required link maps missing from VM archive: {name}")
        native_report = None
        if renderer_built:
            from cartes.native_images import validate_evidence

            try:
                native_report = validate_evidence(staged_root / "native-tests")
            except (OSError, ValueError, KeyError, TypeError) as error:
                raise IntegrityError(
                    f"missing or invalid native render evidence: {error}"
                ) from error
        https_report = None
        if https_required:
            if https_pins is None:
                raise IntegrityError("native HTTPS source fixture is required")
            https_native.validate_export(staged_root / "native-tests" / "https", https_pins)
            https_report = staged_root / "native-tests" / "https" / "cases.json"
        profile_driver = profile_native.validate_driver(
            staged_root / profile_native.DRIVER_RELATIVE
        )
        native_star_report = staged_root / star_catalog_native.RELATIVE
        star_catalog_native.validate_export(native_star_report.parent)
        optional_star_driver = optional_star_native.validate_driver(
            staged_root / optional_star_native.DRIVER_RELATIVE
        )
        return VMBuild(
            tc,
            checks,
            staged,
            golden.name,
            guest.name,
            link_maps,
            host_tar,
            native_report,
            https_report,
            profile_driver,
            native_star_report,
            optional_star_driver,
        )


# --------------------------------------------------------------------------- candidate test

GUEST_TEST = GUEST_HOME / "CandidateTest"
SUPPORT = Path("Library/Application Support")
DIAGNOSTIC_REPORTS = GUEST_HOME / "Library" / "Logs" / "DiagnosticReports"
CRASH_PREFIXES = ("skychart", "varobs", "xplanet", "catgen")
LAUNCH_SCRIPT = (
    '/usr/bin/open -n "$1" || exit 2; i=0; '
    'while ! /usr/bin/pgrep -x "$2" >/dev/null; do /bin/sleep 2; i=$((i + 2)); '
    '[ "$i" -lt "$4" ] || { echo "did not start within $4s"; exit 1; }; done; i=0; '
    'while [ "$i" -lt "$3" ]; do /bin/sleep 2; i=$((i + 2)); '
    '/usr/bin/pgrep -x "$2" >/dev/null || { echo exited; exit 1; }; done; '
    'echo "running $(/usr/bin/pgrep -nx "$2")"'
)


def _tar_tree(tree: Path, dest: Path, arcname: str) -> None:
    def reset(info: tarfile.TarInfo) -> tarfile.TarInfo:
        info.uid = info.gid = 0
        info.uname = info.gname = ""
        return info

    with tarfile.open(dest, "w") as tf:
        tf.add(tree, arcname=arcname, filter=reset)


def _launch(
    runner: Runner,
    guest: Guest,
    app: Path,
    process: str,
    seconds: int = 20,
    start_within: int = 30,
) -> tuple[Check, str | None]:
    """Open the app in the guest's GUI session; it must start within start_within seconds
    (first launch of a quarantined app waits for the user's confirmation) and then stay
    alive for `seconds`."""
    res = runner.run(
        guest.command(
            [
                "/bin/sh",
                "-c",
                LAUNCH_SCRIPT,
                "sh",
                str(app),
                process,
                str(seconds),
                str(start_within),
            ]
        ),
        check=False,
        timeout=seconds + start_within + 120,
    )
    out = res.stdout.strip()
    match = re.fullmatch(r"running ([0-9]+)", out)
    if res.returncode == 0 and match:
        return Check(f"launch.{process}", "pass", f"running after {seconds}s"), match.group(1)
    detail = out or res.stderr.strip()[-200:] or f"exit {res.returncode}"
    return Check(f"launch.{process}", "fail", detail), None


def _bundle_libraries(runner: Runner, guest: Guest, pid: str, dist: Path) -> list[str]:
    res = runner.run(guest.command(["/usr/sbin/lsof", "-p", pid, "-Fn"]), check=False)
    prefix = f"n{dist}/"
    return sorted(
        {
            line[len(prefix) :]
            for line in res.stdout.splitlines()
            if line.startswith(prefix) and line.endswith(".dylib")
        }
    )


def _crash_check(
    runner: Runner, guest: Guest, marker: Path, prefixes: tuple[str, ...] = CRASH_PREFIXES
) -> Check:
    res = runner.run(
        guest.command(
            ["/usr/bin/find", str(DIAGNOSTIC_REPORTS), "-newer", str(marker), "-type", "f"]
        ),
        check=False,
    )
    if res.returncode != 0 and "No such file" not in res.stderr:
        return Check("no_crash_report", "fail", f"cannot list crash reports: {res.stderr[-160:]}")
    crashes = sorted(
        Path(line).name for line in res.stdout.splitlines() if Path(line).name.startswith(prefixes)
    )
    return Check("no_crash_report", "fail" if crashes else "pass", ", ".join(crashes) or "none")


def _ui_target(app: Path, identity: branding.Identity | None) -> nativeui.Target:
    if identity is None:
        return nativeui.Target(app, "skychart", "varobs", GUEST_HOME / SUPPORT / "skychart")
    return nativeui.Target(
        app,
        identity.applications[0].executable,
        identity.applications[1].executable,
        GUEST_HOME / SUPPORT / identity.data_directory,
    )


def _ui_driver(
    host: VMHost, guest: Guest, target: nativeui.Target, evidence: Path
) -> nativeui.Driver:
    from cartes import screen_ocr
    from cartes.vnc import parse_url

    if guest.vnc_url is None:
        raise IntegrityError("automated GUI checks need the VM's VNC display")
    binary = screen_ocr.build(host.runner, host.paths.tools)
    recognizer = screen_ocr.Recognizer(
        host.runner, binary, host.paths.root / "tmp" / f"ocr-{secrets.token_hex(6)}.png"
    )
    return nativeui.Driver(
        host.runner, guest, parse_url(guest.vnc_url), recognizer, evidence, target
    )


def _ui_checks(host: VMHost, guest: Guest, target: nativeui.Target, evidence: Path) -> list[Check]:
    """Answer the former manual questions automatically (cartes.nativeui): the checks
    read the VM display over VNC, drive it with clicks and keys, and keep screenshots
    in `evidence`."""
    try:
        driver = _ui_driver(host, guest, target, evidence)
    except CartesError as error:
        return [
            Check(n, "fail", f"cannot drive the VM display: {error}") for n in nativeui.CHECK_NAMES
        ]
    try:
        return nativeui.run_checks(driver)
    finally:
        driver.close()
        driver.recognizer.scratch.unlink(missing_ok=True)


@contextmanager
def _gatekeeper_approval(
    host: VMHost, guest: Guest, target: nativeui.Target, evidence: Path
) -> Iterator[list[str]]:
    drivers: list[nativeui.Driver] = []

    def make() -> nativeui.Driver:
        drivers.append(_ui_driver(host, guest, target, evidence))
        return drivers[-1]

    try:
        with nativeui.approving_gatekeeper(make) as clicks:
            yield clicks
    finally:
        for driver in drivers:
            driver.recognizer.scratch.unlink(missing_ok=True)


def _report(
    kind: str, subject: str, macos: str, hardware: str, toolchain: bool, checks: list[Check]
) -> dict[str, Any]:
    return {
        "schema_version": 1,
        "kind": kind,
        "subject_sha256": subject,
        "architecture": "arm64",
        "macos": macos.strip(),
        "hardware_arch": hardware.strip(),
        "operator_toolchain_present": toolchain,
        "checks": [
            {
                "name": c.name,
                "kind": "automated",
                "result": c.result,
                "detail": c.detail,
            }
            for c in checks
        ],
    }


def _require_boundary(runner: Runner, guest: Guest, argv: Sequence[str]) -> None:
    failed = [c for c in guest_checks(runner, guest, argv) if c.result != "pass"]
    if failed:
        raise CartesError(
            "test VM boundary not established: "
            + "; ".join(f"{c.name}: {c.detail}" for c in failed)
        )


def _environment(runner: Runner, guest: Guest) -> tuple[str, str]:
    macos = runner.run(guest.command(["/usr/bin/sw_vers", "-productVersion"])).stdout
    hardware = runner.run(guest.command(["/usr/bin/uname", "-m"])).stdout
    return macos, hardware


def candidate_test(
    host: VMHost,
    golden: Golden,
    version: str,
    candidate: Path,
    subject_sha256: str,
    evidence: Path | None,
    *,
    notify: Callable[[str], None] = print,
    identity: branding.Identity | None = None,
) -> dict[str, Any]:
    """Native candidate test in a throwaway clone.

    The unsigned candidate never runs in the operator's session. Launch and crash checks
    run over SSH; the GUI checks (cartes.nativeui) drive the clone's display over its
    loopback VNC server and keep screenshots in `evidence`. With evidence=None only the
    launch checks run, and the report is incomplete by design.
    """
    runner = host.runner
    main_bundle = identity.applications[0].bundle_name if identity else "skychart.app"
    main_executable = identity.applications[0].executable if identity else "skychart"
    with tempfile.TemporaryDirectory() as tmp:
        tar = Path(tmp) / "candidate.tar"
        _tar_tree(candidate, tar, candidate.name)
        digest = sha256_file(tar)
        with build_clone(host, golden, version, vnc=evidence is not None) as (guest, argv):
            _require_boundary(runner, guest, argv)
            guest_tar = GUEST_TEST / "candidate.tar"
            runner.run(guest.command(["/bin/mkdir", "-p", str(GUEST_TEST)]))
            guest.put(runner, tar, guest_tar)
            if sha256(runner, guest, guest_tar) != digest:
                raise IntegrityError("candidate changed in transfer to the test VM")
            runner.run(
                guest.command(["/usr/bin/tar", "-xf", str(guest_tar), "-C", str(GUEST_TEST)])
            )
            marker = GUEST_TEST / ".started"
            runner.run(guest.command(["/usr/bin/touch", str(marker)]))
            dist = GUEST_TEST / candidate.name
            launch, pid = _launch(runner, guest, dist / main_bundle, main_executable)
            launch = Check("launch.skychart", launch.result, launch.detail)
            if pid is not None:
                libs = _bundle_libraries(runner, guest, pid, dist)
                loaded = ", ".join(libs) or "none of its own libraries yet"
                launch = Check(launch.name, launch.result, f"{launch.detail}; loaded: {loaded}")
            checks = [launch]
            if evidence is not None and pid is not None:
                notify(f"running the GUI checks on {candidate.name} in {guest.name}")
                target = _ui_target(dist / main_bundle, identity)
                checks += _ui_checks(host, guest, target, evidence)
            for process in (
                *(
                    (app.executable for app in identity.applications)
                    if identity
                    else ("skychart", "varobs")
                ),
                "xplanet",
            ):
                runner.run(guest.command(["/usr/bin/pkill", "-x", process]), check=False)
            checks.append(
                _crash_check(
                    runner,
                    guest,
                    marker,
                    CRASH_PREFIXES + tuple(app.executable for app in identity.applications)
                    if identity
                    else CRASH_PREFIXES,
                )
            )
            macos, hardware = _environment(runner, guest)
    # The build image has the developer tools; that is allowed for the candidate test.
    return _report("candidate", subject_sha256, macos, hardware, True, checks)


def existing_profile_test(
    host: VMHost,
    clean: Golden,
    version: str,
    candidate: Path,
    baseline: Path,
    *,
    identity: branding.Identity | None = None,
    import_driver: Path | None = None,
) -> Check:
    """Create an upstream profile in a clean guest, then exercise the candidate on it."""
    if import_driver is not None:
        from cartes import profile_native

        if identity is None:
            raise IntegrityError("profile import requires canonical product identity")
        return profile_native.check(
            host, clean, version, candidate, baseline, import_driver, identity
        )
    name = "launch.with_existing_upstream_profile"
    runner = host.runner
    main_bundle = identity.applications[0].bundle_name if identity else "skychart.app"
    main_executable = identity.applications[0].executable if identity else "skychart"
    profile = GUEST_HOME / "Library/Application Support/skychart"
    with tempfile.TemporaryDirectory() as tmp:
        archives = {}
        for label, tree in (("upstream", baseline), ("candidate", candidate)):
            archive = Path(tmp) / f"{label}.tar"
            _tar_tree(tree, archive, tree.name)
            archives[label] = archive
        with build_clone(host, clean, version, graphics=True) as (guest, argv):
            _require_boundary(runner, guest, argv)
            for label, archive in archives.items():
                destination = GUEST_TEST / label
                remote = destination / "candidate.tar"
                runner.run(guest.command(["/bin/mkdir", "-p", str(destination)]))
                guest.put(runner, archive, remote)
                if sha256(runner, guest, remote) != sha256_file(archive):
                    raise IntegrityError("profile-test input changed in transfer")
                runner.run(
                    guest.command(["/usr/bin/tar", "-xf", str(remote), "-C", str(destination)])
                )
            try:
                old_app = GUEST_TEST / "upstream" / baseline.name / "skychart.app"
                launched, _ = _launch(runner, guest, old_app, "skychart")
                if launched.result != "pass":
                    return Check(name, "fail", "upstream baseline: " + launched.detail)
                runner.run(
                    guest.command(["/usr/bin/pkill", "-KILL", "-x", "skychart"]), check=False
                )
                database = profile / "database/cdc.db"
                exists = runner.run(guest.command(["/bin/test", "-s", str(database)]), check=False)
                if exists.returncode != 0:
                    return Check(name, "fail", "upstream did not create a nonempty database")
                # Match the reported upgrade case: a real upstream database, without an INI.
                runner.run(guest.command(["/bin/rm", "-f", str(profile / "skychart.ini")]))
                app = GUEST_TEST / "candidate" / candidate.name / main_bundle
                launched, _ = _launch(runner, guest, app, main_executable)
                if launched.result != "pass":
                    return Check(name, "fail", "upstream database, no INI; " + launched.detail)
                trace = runner.run(
                    guest.command(["/bin/cat", str(profile / "cdc_trace.txt")]), check=False
                )
                revision = re.search(
                    r"Program version\s*:\s*" + re.escape(version) + r" g([0-9a-f]{12})(?:\s|$)",
                    trace.stdout,
                )
                if trace.returncode != 0 or revision is None:
                    return Check(name, "fail", "candidate trace lacks the expected build revision")
                return Check(
                    name,
                    "pass",
                    "upstream database, no INI; "
                    + launched.detail
                    + "; trace revision "
                    + version
                    + " g"
                    + revision.group(1),
                )
            finally:
                runner.run(
                    guest.command(["/usr/bin/pkill", "-KILL", "-x", "skychart"]), check=False
                )


QUARANTINE = "com.apple.quarantine"
GUEST_DOWNLOADS = GUEST_HOME / "Downloads"
GUEST_MOUNT = GUEST_HOME / "dmg"
INSTALL_DIR = Path("/Applications")
TOOLCHAIN_PROBE = (
    ": developer-tools-probe; "
    "/bin/test -e /Library/Developer/CommandLineTools/usr/bin/clang && exit 0; "
    "command -v fpc || command -v lazbuild || command -v brew"
)


def _quarantine(runner: Runner, guest: Guest, path: Path) -> tuple[bool, str]:
    res = runner.run(guest.command(["/usr/bin/xattr", "-p", QUARANTINE, str(path)]), check=False)
    value = res.stdout.strip()
    return res.returncode == 0 and bool(value), value


def final_test(
    host: VMHost,
    clean: Golden,
    version: str,
    dmg: Path,
    subject_sha256: str,
    evidence: Path | None,
    *,
    notify: Callable[[str], None] = print,
    identity: branding.Identity | None = None,
) -> dict[str, Any]:
    """Final test as a customer would meet the release, in a clone of the clean image:
    the notarized DMG is quarantined like a browser download, Gatekeeper must accept it
    and the installed app, the app is installed from the mounted image to /Applications
    and launched (the first-launch Gatekeeper confirmation is clicked on the VM display),
    then the GUI checks (cartes.nativeui) run with screenshots kept in `evidence`; with
    evidence=None only the launch checks run. The report records whether developer tools
    are present."""
    runner = host.runner
    folder = identity.name if identity else DIST_DIR_NAME
    main_bundle = identity.applications[0].bundle_name if identity else "skychart.app"
    main_executable = identity.applications[0].executable if identity else "skychart"
    processes = (
        (*(app.executable for app in identity.applications), "xplanet")
        if identity
        else ("skychart", "varobs", "xplanet")
    )
    with build_clone(host, clean, version, vnc=evidence is not None) as (guest, argv):
        _require_boundary(runner, guest, argv)
        gdmg = GUEST_DOWNLOADS / dmg.name
        runner.run(guest.command(["/bin/mkdir", "-p", str(GUEST_DOWNLOADS), str(GUEST_MOUNT)]))
        guest.put(runner, dmg, gdmg)
        if sha256(runner, guest, gdmg) != subject_sha256:
            raise IntegrityError("DMG changed in transfer to the test VM")
        stamp = f"0083;{int(time.time()):08x};Safari;"
        runner.run(guest.command(["/usr/bin/xattr", "-w", QUARANTINE, stamp, str(gdmg)]))
        ok, value = _quarantine(runner, guest, gdmg)
        checks = [Check("quarantine.present", "pass" if ok else "fail", value or "missing")]
        res = runner.run(guest.command([*gatekeeper.spctl_args("open"), str(gdmg)]), check=False)
        checks.append(
            gatekeeper.interpret("gatekeeper.assess_dmg", res.returncode, res.stdout + res.stderr)
        )
        runner.run(
            guest.command(
                [
                    "/usr/bin/hdiutil",
                    "attach",
                    "-nobrowse",
                    "-readonly",
                    "-noautoopen",
                    "-mountpoint",
                    str(GUEST_MOUNT),
                    str(gdmg),
                ]
            )
        )
        standalone = appbundle.enabled(version)
        item = main_bundle if standalone else folder
        runner.run(guest.command(["/bin/cp", "-R", str(GUEST_MOUNT / item), str(INSTALL_DIR)]))
        runner.run(guest.command(["/usr/bin/hdiutil", "detach", str(GUEST_MOUNT)]), check=False)
        installed = INSTALL_DIR / item
        app = installed if standalone else installed / main_bundle
        inherited, _ = _quarantine(runner, guest, app)
        if not inherited:
            # Finder propagates quarantine from a quarantined image; cp may not.
            runner.run(guest.command(["/usr/bin/xattr", "-w", QUARANTINE, stamp, str(app)]))
        checks[0] = Check(
            "quarantine.present",
            checks[0].result,
            f"{checks[0].detail}; installed app "
            + ("inherited it" if inherited else "quarantined as Finder would"),
        )
        res = runner.run(guest.command([*gatekeeper.spctl_args("execute"), str(app)]), check=False)
        checks.append(
            gatekeeper.interpret("gatekeeper.assess_app", res.returncode, res.stdout + res.stderr)
        )
        marker = GUEST_DOWNLOADS / ".started"
        runner.run(guest.command(["/usr/bin/touch", str(marker)]))
        target = _ui_target(app, identity)
        if evidence is not None:
            with _gatekeeper_approval(host, guest, target, evidence) as clicks:
                launch, pid = _launch(runner, guest, app, main_executable, start_within=180)
            if clicks:
                answered = f"; Gatekeeper prompt answered: {', '.join(clicks)}"
                launch = Check(launch.name, launch.result, launch.detail + answered)
        else:
            launch, pid = _launch(runner, guest, app, main_executable)
        launch = Check("launch.skychart", launch.result, launch.detail)
        if pid is not None:
            libs = _bundle_libraries(runner, guest, pid, installed)
            loaded = ", ".join(libs) or "none of its own libraries yet"
            launch = Check(launch.name, launch.result, f"{launch.detail}; loaded: {loaded}")
        if standalone and launch.result == "pass":
            renderer = app / "Contents/Helpers/xplanet"
            probe = runner.run(guest.command([str(renderer), "--version"]), check=False)
            if probe.returncode != 0 or not probe.stdout.startswith("Xplanet "):
                launch = Check(
                    launch.name, "fail", f"embedded Xplanet did not start: {probe.stderr}"
                )
            else:
                launch = Check(launch.name, "pass", f"{launch.detail}; embedded Xplanet starts")
        checks.append(launch)
        if evidence is not None and launch.result == "pass":
            notify(f"running the GUI checks on {folder} in {guest.name}")
            checks += _ui_checks(host, guest, target, evidence)
        for process in processes:
            runner.run(guest.command(["/usr/bin/pkill", "-x", process]), check=False)
        checks.append(_crash_check(runner, guest, marker, processes))
        probe = runner.run(guest.command(["/bin/sh", "-c", TOOLCHAIN_PROBE]), check=False)
        macos, hardware = _environment(runner, guest)
    return _report("final", subject_sha256, macos, hardware, probe.returncode == 0, checks)


# --------------------------------------------------------------------------- maintenance


def status(host: VMHost, spec: VMSpec, tc_lock: ToolchainArch, repo_root: Path) -> dict[str, Any]:
    name = golden_name(spec, tc_lock, repo_root)
    clean_image = clean_name(spec, repo_root)
    vms = host.tart.vms()
    return {
        "tart": str(host.tart.binary),
        "golden": name,
        "golden_ready": find_golden(host, name) is not None,
        "clean": clean_image,
        "clean_ready": find_golden(host, clean_image) is not None,
        "vms": {
            n: {"running": bool(v.get("Running")), "state": v.get("State")} for n, v in vms.items()
        },
    }


def clean(
    host: VMHost, current_golden: str, *, goldens: bool, current_clean: str | None = None
) -> list[str]:
    """Delete leftover build/provisioning clones (and outdated images if asked)."""
    removed = []
    for name, info in host.tart.vms().items():
        if info.get("Running"):
            continue
        stale = name.startswith((BUILD_PREFIX, PROVISION_PREFIX))
        old_golden = (
            goldens
            and name.startswith((GOLDEN_PREFIX, CLEAN_PREFIX))
            and name not in (current_golden, current_clean)
        )
        if stale or old_golden:
            host.tart.delete(name)
            host.paths.golden_meta(name).unlink(missing_ok=True)
            removed.append(name)
    return removed


def make_host(runner: Runner, spec: VMSpec, root: Path, resources: Resources) -> VMHost:
    paths = VMPaths(root)
    try:
        binary = ensure_tart(runner, spec, paths)
    except CommandError as exc:
        raise IntegrityError(f"Tart verification failed: {exc}") from exc
    return VMHost(runner, Tart(runner, binary, paths), paths, resources)
