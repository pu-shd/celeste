"""Build credential boundary.

Upstream build scripts execute arbitrary code, so compilation runs as a separate,
non-administrator macOS account. These checks run *as that account* and must each prove
that a credential is unreachable. A check passes only on positive evidence of denial; an
unexpected result fails the boundary.
"""

from __future__ import annotations

import getpass
import re
from collections.abc import Sequence
from dataclasses import dataclass
from pathlib import Path

from cartes.errors import CartesError
from cartes.runner import Runner

BUILD_PATH = "/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"


@dataclass(frozen=True)
class Check:
    name: str
    result: str  # "pass" | "fail"
    detail: str

    def as_dict(self) -> dict[str, str]:
        return {"name": self.name, "result": self.result, "detail": self.detail}


def as_build_user(
    user: str, home: Path, argv: Sequence[str], extra_env: dict[str, str] | None = None
) -> list[str]:
    """Wrap argv to run as the build user with a minimal, explicit environment."""
    env = {"HOME": str(home), "PATH": BUILD_PATH, "LANG": "C", "LC_ALL": "C", "USER": user}
    env.update(extra_env or {})
    return [
        "sudo",
        "-n",
        "-u",
        user,
        "-H",
        "/usr/bin/env",
        "-i",
        *[f"{k}={v}" for k, v in sorted(env.items())],
        *argv,
    ]


def operator_secret_paths(operator_home: Path) -> list[Path]:
    return [
        operator_home / "Library" / "Keychains",
        operator_home / ".config" / "gh",
        operator_home / ".appstoreconnect",
        operator_home / ".ssh",
        operator_home / ".gitconfig",
        operator_home,
    ]


def run_checks(
    runner: Runner,
    user: str,
    home: Path,
    operator: str | None = None,
    operator_home: Path | None = None,
    notary_profile: str | None = None,
) -> list[Check]:
    operator = operator or getpass.getuser()
    operator_home = operator_home or Path.home()
    checks: list[Check] = []

    if user == operator or user == "root":
        return [Check("distinct_account", "fail", f"build user {user!r} is not separate")]
    checks.append(Check("distinct_account", "pass", f"{user} != {operator}"))

    who = runner.run(as_build_user(user, home, ["/usr/bin/id", "-un"]), check=False)
    if who.returncode != 0 or who.stdout.strip() != user:
        checks.append(
            Check(
                "sudo_to_build_user",
                "fail",
                "cannot run non-interactively as build user; see docs/build.md",
            )
        )
        return checks
    checks.append(Check("sudo_to_build_user", "pass", "sudo -n -u works"))

    admin = runner.run(
        ["/usr/sbin/dseditgroup", "-o", "checkmember", "-m", user, "admin"], check=False
    )
    if admin.returncode == 0 or "is a member" in admin.stdout:
        checks.append(Check("not_admin", "fail", f"{user} is an administrator"))
    else:
        checks.append(Check("not_admin", "pass", "not in admin group"))

    sudo_list = runner.run(as_build_user(user, home, ["/usr/bin/sudo", "-n", "-l"]), check=False)
    if sudo_list.returncode == 0:
        checks.append(Check("no_sudo", "fail", f"{user} can run sudo without a password"))
    else:
        checks.append(Check("no_sudo", "pass", "sudo -n -l denied"))

    ids = runner.run(
        as_build_user(
            user, home, ["/usr/bin/security", "find-identity", "-v", "-p", "codesigning"]
        ),
        check=False,
    )
    m = re.search(r"(\d+) valid identities found", ids.stdout)
    if m and m.group(1) == "0":
        checks.append(Check("no_signing_identities", "pass", "0 valid identities"))
    else:
        checks.append(
            Check(
                "no_signing_identities",
                "fail",
                "build user can see code signing identities or check was inconclusive",
            )
        )

    for path in operator_secret_paths(operator_home):
        res = runner.run(as_build_user(user, home, ["/bin/ls", "-d", f"{path}/."]), check=False)
        name = f"no_read:{path.name or path}"
        if res.returncode != 0 and (
            "Permission denied" in res.stderr or "No such file" in res.stderr
        ):
            checks.append(Check(name, "pass", res.stderr.strip().splitlines()[-1][:120]))
        elif path == operator_home:
            # The home directory may be traversable (macOS default is 0750 + ACLs); listing
            # its contents must still be denied.
            listing = runner.run(as_build_user(user, home, ["/bin/ls", str(path)]), check=False)
            ok = listing.returncode != 0
            checks.append(
                Check(
                    name,
                    "pass" if ok else "fail",
                    "listing denied" if ok else "operator home is listable",
                )
            )
        else:
            checks.append(Check(name, "fail", f"build user can read {path}"))

    if notary_profile:
        res = runner.run(
            as_build_user(
                user,
                home,
                ["/usr/bin/xcrun", "notarytool", "history", "--keychain-profile", notary_profile],
            ),
            check=False,
        )
        checks.append(
            Check(
                "no_notary_profile",
                "pass" if res.returncode != 0 else "fail",
                "notarytool profile unavailable"
                if res.returncode != 0
                else "build user can use the notarization profile",
            )
        )
    return checks


def require_pass(checks: list[Check]) -> None:
    failed = [c for c in checks if c.result != "pass"]
    if not checks or failed:
        details = "; ".join(f"{c.name}: {c.detail}" for c in failed) or "no checks ran"
        raise CartesError(f"build credential boundary not established: {details}")
