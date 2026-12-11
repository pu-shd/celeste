"""Native macOS test gate.

Two kinds of evidence are required for every published architecture:

* Structural checks the operator runs without executing candidate code (architectures,
  linked libraries, required files).
* A native test report: with the VM backend, produced unattended in a disposable VM
  (cartes.vm with the in-guest checker in cartes.native_gui, which answers the
  MANUAL_PROMPTS questions as automated checks); otherwise by `scripts/run.sh` on a Mac
  session that can show the GUI, where an operator answers MANUAL_PROMPTS. A required
  check that is missing counts as a failure.
"""

from __future__ import annotations

import os
import platform
import shutil
import signal
import subprocess
import time
from collections.abc import Callable
from pathlib import Path
from typing import Any

from cartes import branding, icons
from cartes.boundary import Check
from cartes.errors import IntegrityError
from cartes.fsutil import load_json, sha256_file
from cartes.inventory import Entry, archs, dependency_problems, linked_libraries
from cartes.runner import Runner
from cartes.schemas import validate

REQUIRED_PATHS = (
    "skychart.app/Contents/MacOS/skychart",
    "skychart.app/Contents/Info.plist",
    "varobs.app/Contents/MacOS/varobs",
    "libcalceph.dylib",
    "data/jpleph/default-de441-1.bsp",
    "data/jpleph/default-de441-2.bsp",
    "data/jpleph/catoastro-planfit.bin",
    "libcdcwcs.dylib",
    "libchealpix.dylib",
    "data/planet/xplanet",
    "skychart.app/Contents/Frameworks/libssl.3.dylib",
    "skychart.app/Contents/Frameworks/libcrypto.3.dylib",
)
FORBIDDEN_PREFIXES = ("data/quicksat",)
FORBIDDEN_NAMES = {
    "libgetdss.dylib",
    "realsky",
    "plan404",
    "libplan404.dylib",
    "libpasplan404.so.1",
    "libplan404.so",
    "libplan404.dll",
}

REQUIRED_REPORT_CHECKS = {
    "candidate": (
        "launch.with_existing_upstream_profile",
        "launch.skychart",
        "launch.varobs",
        "no_crash_report",
        "render.default_chart",
        "details.html",
        "dss.html_dialog",
        "ephemeris.planets",
        "catalog.stars",
        "xplanet.planet_image",
        "network.https_download",
        "telescope.indi_or_ascom_dialog",
    ),
    "final": (
        "quarantine.present",
        "gatekeeper.assess_dmg",
        "gatekeeper.assess_app",
        "launch.skychart",
        "launch.varobs",
        "no_crash_report",
        "render.default_chart",
        "details.html",
        "dss.html_dialog",
        "ephemeris.planets",
        "catalog.stars",
        "xplanet.planet_image",
        "network.https_download",
        "telescope.indi_or_ascom_dialog",
    ),
}

MANUAL_PROMPTS = {
    "details.html": (
        "Does the object details window show data and images, with working links, "
        "selection/copying and scrolling?"
    ),
    "dss.html_dialog": "Does the DSS dialog display HTML status/error messages without crashing?",
    "render.default_chart": "Does the default sky chart render with stars, grid, and labels?",
    "ephemeris.planets": "Do planets appear and does Search > Planet find Jupiter?",
    "catalog.stars": "Does zooming in show additional catalog stars?",
    "xplanet.planet_image": (
        "Does View > Solar System Information > Jupiter show a rendered planet picture, "
        "and does the object Details pane for Jupiter show its planet thumbnail?"
    ),
    "network.https_download": (
        "Does Update > orbital elements (or a DSS image download) succeed over HTTPS?"
    ),
    "telescope.indi_or_ascom_dialog": (
        "Does Telescope > Connect open the INDI/telescope settings without crashing?"
    ),
    "launch.varobs": "Does Tools > Variable star observation (varobs) open?",
}


def structural_checks(runner: Runner, root: Path, entries: list[Entry], arch: str) -> list[Check]:
    checks: list[Check] = []
    paths = {e.path for e in entries}
    required: tuple[str, ...] = REQUIRED_PATHS
    if (root / branding.IDENTITY_FILENAME).exists():
        identity = branding.validate_distribution(root)
        if identity.version is not None or (root / icons.MANIFEST).exists():
            try:
                result = icons.validate_distribution(root)
                checks.append(
                    Check("product.icons", "pass", f"{len(result['icons'])} approved icons")
                )
            except IntegrityError as error:
                checks.append(Check("product.icons", "fail", str(error)))
        main = identity.applications[0]
        required = (
            *(p for p in REQUIRED_PATHS if not p.startswith(("skychart.app/", "varobs.app/"))),
            branding.IDENTITY_FILENAME,
            *(
                app.bundle_name + "/Contents/MacOS/" + app.executable
                for app in identity.applications
            ),
            *(app.bundle_name + "/Contents/Info.plist" for app in identity.applications),
            main.bundle_name + "/Contents/Frameworks/libssl.3.dylib",
            main.bundle_name + "/Contents/Frameworks/libcrypto.3.dylib",
        )
    missing = [p for p in required if p not in paths]
    checks.append(
        Check(
            "required_files",
            "fail" if missing else "pass",
            f"missing: {', '.join(missing)}" if missing else f"{len(required)} present",
        )
    )
    forbidden = sorted(
        p
        for p in paths
        if p.startswith(FORBIDDEN_PREFIXES)
        or any(part.casefold() in FORBIDDEN_NAMES for part in Path(p).parts)
    )
    checks.append(
        Check(
            "excluded_content_absent",
            "fail" if forbidden else "pass",
            ", ".join(forbidden[:5]) or "none",
        )
    )
    machos = [e for e in entries if e.kind == "file" and e.macho]
    if not machos:
        checks.append(Check("macho_present", "fail", "no Mach-O files found"))
        return checks
    wrong_arch, dep_problems = [], []
    for e in machos:
        path = root / e.path
        found = archs(runner, path)
        if found != [arch]:
            wrong_arch.append(f"{e.path}: {found}")
        own_id = None
        if e.path.endswith(".dylib"):
            out = runner.run(["/usr/bin/otool", "-D", str(path)]).stdout.splitlines()
            own_id = out[1].strip() if len(out) > 1 else None
        dep_problems += dependency_problems(e.path, linked_libraries(runner, path), own_id)
    checks.append(
        Check(
            "architecture",
            "fail" if wrong_arch else "pass",
            "; ".join(wrong_arch[:10]) or f"{len(machos)} Mach-O files are {arch}",
        )
    )
    checks.append(
        Check(
            "linked_libraries",
            "fail" if dep_problems else "pass",
            "; ".join(dep_problems[:10]) or "all within bundle or system",
        )
    )
    return checks


def import_report(
    report_path: Path, repo_root: Path, *, kind: str, subject_sha256: str, arch: str
) -> dict[str, Any]:
    """Validate a native test report and return a release-record summary."""
    report = load_json(report_path)
    validate("native-test", report, repo_root, label=str(report_path))
    if report["kind"] != kind:
        raise IntegrityError(f"report kind is {report['kind']!r}, expected {kind!r}")
    if report["subject_sha256"] != subject_sha256:
        raise IntegrityError("native test report was produced for different bytes; re-run it")
    if report["architecture"] != arch:
        raise IntegrityError(f"report architecture {report['architecture']} is not {arch}")
    if kind == "final" and report["operator_toolchain_present"]:
        raise IntegrityError("final distribution must be tested without the development toolchain")
    results = {c["name"]: c["result"] for c in report["checks"]}
    missing = [n for n in REQUIRED_REPORT_CHECKS[kind] if n not in results]
    failed = sorted(n for n, r in results.items() if r != "pass")
    if missing or failed:
        raise IntegrityError(
            f"native {kind} tests incomplete or failing; missing: {missing}, failed: {failed}"
        )
    return {
        "report_sha256": sha256_file(report_path),
        "macos": report["macos"],
        "passed": len(results),
        "failed": 0,
    }


# ---------------------------------------------------------------------------------------
# Report generation (scripts/run.sh). Runs on the Mac under test, in a GUI session.


def toolchain_present() -> bool:
    return (
        any(shutil.which(t) for t in ("fpc", "lazbuild"))
        or Path("/Library/Developer/CommandLineTools/usr/bin/clang").exists()
    )


def crash_reports_since(start: float, names: tuple[str, ...]) -> list[str]:
    found = []
    for d in (Path.home() / "Library/Logs/DiagnosticReports",):
        if d.is_dir():
            for p in d.iterdir():
                if p.name.startswith(names) and p.stat().st_mtime >= start:
                    found.append(p.name)
    return sorted(found)


def launch_check(executable: Path, seconds: float = 20.0) -> Check:
    """Launch, require the process to stay alive, then terminate it."""
    name = f"launch.{executable.name}"
    if not os.access(executable, os.X_OK):
        return Check(name, "fail", f"{executable} is not executable")
    proc = subprocess.Popen(
        [str(executable)],
        cwd=executable.parent,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if proc.poll() is not None:
            return Check(name, "fail", f"exited early with status {proc.returncode}")
        time.sleep(0.5)
    proc.send_signal(signal.SIGTERM)
    try:
        proc.wait(timeout=15)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait()
    return Check(name, "pass", f"running after {seconds:.0f}s")


def main_bundle(dist: Path) -> Path:
    if dist.suffix.lower() == ".app":
        if dist.is_symlink() or not dist.is_dir():
            raise IntegrityError(f"missing or unsafe application bundle: {dist}")
        branding.read_distribution_identity(dist / "Contents/Resources")
        return dist
    metadata = dist / branding.IDENTITY_FILENAME
    name = (
        branding.read_distribution_identity(dist).applications[0].bundle_name
        if metadata.exists() or metadata.is_symlink()
        else "skychart.app"
    )
    app = dist / name
    if app.is_symlink() or not app.is_dir():
        raise IntegrityError(f"missing or unsafe application bundle: {app}")
    return app


def make_report(
    kind: str,
    subject_sha256: str,
    arch: str,
    dist: Path,
    ask: Callable[[str], str],
    pre_checks: list[Check] | None = None,
) -> dict[str, Any]:
    identity: branding.Identity | None
    if dist.suffix.lower() == ".app":
        app = main_bundle(dist)
        identity = branding.read_distribution_identity(app / "Contents/Resources")
    else:
        identity = (
            branding.validate_distribution(dist)
            if (dist / branding.IDENTITY_FILENAME).exists()
            else None
        )
        app = dist / (identity.applications[0].bundle_name if identity else "skychart.app")
    main = identity.applications[0] if identity else None
    executable = app / "Contents/MacOS" / (main.executable if main else "skychart")
    product = identity.name if identity else dist.name
    processes = (
        (*(item.executable for item in identity.applications), "xplanet")
        if identity
        else ("skychart", "varobs", "xplanet")
    )
    start = time.time()
    checks = list(pre_checks or [])
    launch = launch_check(executable)
    checks.append(Check("launch.skychart", launch.result, launch.detail))
    print(f"{product} will now be launched for manual checks. Leave it open while answering.")
    proc = subprocess.Popen(["/usr/bin/open", "-W", "-n", str(app)])
    for check_name, question in MANUAL_PROMPTS.items():
        answer = ""
        while answer not in ("y", "n"):
            answer = ask(f"{question} [y/n] ").strip().lower()
        note = ask("  notes (optional): ").strip()
        checks.append(Check(check_name, "pass" if answer == "y" else "fail", note))
    print(f"Quit {product} to finish.")
    proc.wait()
    crashes = crash_reports_since(start, processes)
    checks.append(
        Check("no_crash_report", "fail" if crashes else "pass", ", ".join(crashes) or "none")
    )
    return {
        "schema_version": 1,
        "kind": kind,
        "subject_sha256": subject_sha256,
        "architecture": arch,
        "macos": platform.mac_ver()[0],
        "hardware_arch": platform.machine(),
        "operator_toolchain_present": toolchain_present(),
        "checks": [
            {
                "name": c.name,
                "kind": "manual" if c.name in MANUAL_PROMPTS else "automated",
                "result": c.result,
                "detail": c.detail,
            }
            for c in checks
        ],
    }
