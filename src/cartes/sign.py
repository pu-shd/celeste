"""Developer ID signing with an explicitly selected identity, inside-out, without --deep."""

from __future__ import annotations

import plistlib
import re
from pathlib import Path

from cartes.boundary import Check
from cartes.errors import CartesError, IntegrityError
from cartes.inventory import Entry
from cartes.runner import Runner

TEAM_RE = re.compile(r'"Developer ID Application: .+ \(([A-Z0-9]{10})\)"')


def validate_identity(runner: Runner, identity: str, team_id: str) -> str:
    """Return the identity's common name after checking it is a valid Developer ID for team_id."""
    out = runner.run(["/usr/bin/security", "find-identity", "-v", "-p", "codesigning"]).stdout
    for line in out.splitlines():
        if identity in line.split():
            m = TEAM_RE.search(line)
            if not m:
                raise IntegrityError(
                    f"identity {identity} is not a Developer ID Application certificate"
                )
            if m.group(1) != team_id:
                raise IntegrityError(
                    f"identity {identity} belongs to team {m.group(1)}, expected {team_id}"
                )
            return line.split('"')[1]
    raise IntegrityError(f"signing identity {identity} is not a valid identity in the keychain")


def bundle_dirs(entries: list[Entry]) -> list[str]:
    return [
        e.path
        for e in entries
        if e.kind == "dir" and e.path.endswith((".app", ".framework", ".bundle", ".xpc"))
    ]


def main_executables(root: Path, bundles: list[str]) -> set[str]:
    mains = set()
    for b in bundles:
        info = root / b / "Contents" / "Info.plist"
        if info.is_file():
            with info.open("rb") as fh:
                exe = plistlib.load(fh).get("CFBundleExecutable")
            if exe:
                mains.add(f"{b}/Contents/MacOS/{exe}")
    return mains


def signing_order(root: Path, entries: list[Entry]) -> list[str]:
    """Nested code first: standalone Mach-O files (deepest first), then bundles (deepest first)."""
    bundles = bundle_dirs(entries)
    mains = main_executables(root, bundles)
    files = [e.path for e in entries if e.kind == "file" and e.macho and e.path not in mains]

    def depth(p: str) -> tuple[int, str]:
        return (-p.count("/"), p)

    return sorted(files, key=depth) + sorted(bundles, key=depth)


def sign_tree(
    runner: Runner, root: Path, entries: list[Entry], identity: str, entitlements: Path
) -> list[str]:
    order = signing_order(root, entries)
    if not order:
        raise CartesError("nothing to sign")
    for rel in order:
        target = root / rel
        args = [
            "/usr/bin/codesign",
            "--force",
            "--timestamp",
            "--options",
            "runtime",
            "--sign",
            identity,
        ]
        if "Sparkle.framework" in target.parts:
            args += ["--preserve-metadata=identifier,entitlements"]
        elif target.suffix in (".app", "") and not rel.endswith(".dylib"):
            args += ["--entitlements", str(entitlements)]
        runner.run([*args, str(target)])
    return order


def verify_signature(runner: Runner, path: Path, team_id: str, *, deep: bool = False) -> Check:
    name = f"codesign:{path.name}"
    verify = ["/usr/bin/codesign", "--verify", "--strict", "--verbose=2"]
    if deep:
        verify.append("--deep")
    res = runner.run([*verify, str(path)], check=False)
    if res.returncode != 0:
        return Check(name, "fail", res.stderr.strip()[-200:])
    info = runner.run(["/usr/bin/codesign", "-dvv", str(path)], check=False)
    details = info.stderr + info.stdout
    problems = []
    if f"TeamIdentifier={team_id}" not in details:
        problems.append("wrong or missing TeamIdentifier")
    if "Authority=Developer ID Application:" not in details:
        problems.append("not signed by Developer ID Application")
    if "Timestamp=" not in details:
        problems.append("no secure timestamp")
    if not re.search(r"flags=0x[0-9a-f]*\(runtime\)|flags=0x[0-9a-f]+\([^)]*runtime", details):
        problems.append("hardened runtime not enabled")
    if problems:
        return Check(name, "fail", "; ".join(problems))
    return Check(name, "pass", "valid Developer ID signature with hardened runtime")


def verify_tree(runner: Runner, root: Path, order: list[str], team_id: str) -> list[Check]:
    checks = [verify_signature(runner, root / rel, team_id) for rel in order]
    for b in [p for p in order if p.endswith(".app")]:
        c = verify_signature(runner, root / b, team_id, deep=True)
        checks.append(Check(f"deep-{c.name}", c.result, c.detail))
    return checks
