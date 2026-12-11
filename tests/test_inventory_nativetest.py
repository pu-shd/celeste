from __future__ import annotations

import json
from pathlib import Path

import pytest

from cartes import inventory, nativetest
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file
from tests.fakes import FakeRunner

MACHO = b"\xcf\xfa\xed\xfe" + b"\0" * 28


def test_macho_detection(tmp_path: Path) -> None:
    (tmp_path / "bin").write_bytes(MACHO)
    (tmp_path / "fat").write_bytes(b"\xca\xfe\xba\xbe\0\0\0\x02")
    (tmp_path / "Java.class").write_bytes(b"\xca\xfe\xba\xbe\0\0\0\x41")
    (tmp_path / "text").write_text("hello")
    assert inventory.is_macho(tmp_path / "bin")
    assert inventory.is_macho(tmp_path / "fat")
    assert not inventory.is_macho(tmp_path / "Java.class")
    assert not inventory.is_macho(tmp_path / "text")


def test_scan_rejects_escaping_symlinks(tmp_path: Path) -> None:
    root = tmp_path / "b"
    root.mkdir()
    (root / "ok").write_text("x")
    (root / "inner").symlink_to("ok")
    assert [e.kind for e in inventory.scan(root)] == ["symlink", "file"]
    (root / "bad").symlink_to("../../etc/passwd")
    with pytest.raises(IntegrityError, match="escapes"):
        inventory.scan(root)


def test_compare_trees_detects_changes(tmp_path: Path) -> None:
    root = tmp_path / "b"
    root.mkdir()
    (root / "a").write_text("1")
    before = inventory.scan(root)
    (root / "a").write_text("2")
    (root / "new").write_text("x")
    diffs = inventory.compare_trees(before, inventory.scan(root))
    assert diffs == ["unexpected: new", "changed: a"]


def test_dependency_policy() -> None:
    libs = [
        "/usr/lib/libSystem.B.dylib",
        "/opt/homebrew/opt/openssl@3/lib/libssl.3.dylib",
        "@executable_path/../Frameworks/libssl.3.dylib",
        "/Users/dev/lazarus/x.dylib",
        "libcalceph.dylib",
    ]
    problems = inventory.dependency_problems("bin", libs, install_name="libcalceph.dylib")
    assert len(problems) == 2
    assert "/opt/homebrew" in problems[0] and "/Users/dev" in problems[1]


def _dist(tmp_path: Path) -> Path:
    dist = tmp_path / "Cartes du Ciel"
    for rel in nativetest.REQUIRED_PATHS:
        p = dist / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(MACHO if not rel.endswith(".plist") else b"<plist/>")
    return dist


def _tools(arch: str = "arm64", dep: str = "/usr/lib/libSystem.B.dylib") -> FakeRunner:
    return (
        FakeRunner()
        .on("/usr/bin/lipo", out=f"{arch}\n")
        .on(
            "/usr/bin/otool",
            "-L",
            fn=lambda a: (0, f"{a[-1]}:\n\t{dep} (compatibility version 1.0.0)\n", ""),
        )
        .on("/usr/bin/otool", "-D", fn=lambda a: (0, f"{a[-1]}:\nlibx.dylib\n", ""))
    )


def test_structural_checks_pass(tmp_path: Path) -> None:
    dist = _dist(tmp_path)
    checks = nativetest.structural_checks(_tools(), dist, inventory.scan(dist), "arm64")
    assert {c.name: c.result for c in checks} == {
        "required_files": "pass",
        "excluded_content_absent": "pass",
        "architecture": "pass",
        "linked_libraries": "pass",
    }


def test_structural_checks_catch_wrong_arch_and_homebrew(tmp_path: Path) -> None:
    dist = _dist(tmp_path)
    entries = inventory.scan(dist)
    by_name = {
        c.name: c
        for c in nativetest.structural_checks(_tools(arch="x86_64"), dist, entries, "arm64")
    }
    assert by_name["architecture"].result == "fail"
    by_name = {
        c.name: c
        for c in nativetest.structural_checks(
            _tools(dep="/opt/homebrew/lib/libpng.dylib"), dist, entries, "arm64"
        )
    }
    assert by_name["linked_libraries"].result == "fail"


def test_structural_checks_catch_missing_and_nonfree(tmp_path: Path) -> None:
    dist = _dist(tmp_path)
    (dist / "libcalceph.dylib").unlink()
    (dist / "data" / "quicksat").mkdir()
    (dist / "data" / "quicksat" / "quicksat.exe").write_text("MZ")
    by_name = {
        c.name: c
        for c in nativetest.structural_checks(_tools(), dist, inventory.scan(dist), "arm64")
    }
    assert by_name["required_files"].result == "fail"
    assert by_name["excluded_content_absent"].result == "fail"


def _report(tmp_path: Path, report_kind: str, subject: str, **over: object) -> Path:
    kind = report_kind
    checks = [
        {"name": n, "kind": "automated", "result": "pass"}
        for n in nativetest.REQUIRED_REPORT_CHECKS[kind]
    ]
    doc = {
        "schema_version": 1,
        "kind": kind,
        "subject_sha256": subject,
        "architecture": "arm64",
        "macos": "27.0",
        "hardware_arch": "arm64",
        "operator_toolchain_present": False,
        "checks": checks,
        **over,
    }
    path = tmp_path / f"{kind}.json"
    path.write_text(json.dumps(doc))
    return path


def test_report_import(tmp_path: Path, repo_root: Path) -> None:
    subject = "a" * 64
    rep = _report(tmp_path, "final", subject)
    summary = nativetest.import_report(
        rep, repo_root, kind="final", subject_sha256=subject, arch="arm64"
    )
    assert summary == {
        "report_sha256": sha256_file(rep),
        "macos": "27.0",
        "passed": len(nativetest.REQUIRED_REPORT_CHECKS["final"]),
        "failed": 0,
    }


@pytest.mark.parametrize(
    "over,match",
    [
        ({"subject_sha256": "b" * 64}, "different bytes"),
        ({"kind": "candidate"}, "kind"),
        ({"operator_toolchain_present": True}, "without the development toolchain"),
        (
            {"checks": [{"name": "launch.skychart", "kind": "automated", "result": "pass"}]},
            "missing",
        ),
        ({"architecture": "x86_64"}, "does not match"),
    ],
)
def test_report_rejections(
    tmp_path: Path, repo_root: Path, over: dict[str, object], match: str
) -> None:
    rep = _report(tmp_path, "final", "a" * 64, **over)
    with pytest.raises(Exception, match=match):
        nativetest.import_report(
            rep, repo_root, kind="final", subject_sha256="a" * 64, arch="arm64"
        )


def test_report_with_failed_check(tmp_path: Path, repo_root: Path) -> None:
    rep = _report(tmp_path, "candidate", "a" * 64)
    doc = json.loads(rep.read_text())
    doc["checks"][3]["result"] = "fail"
    rep.write_text(json.dumps(doc))
    with pytest.raises(IntegrityError, match="failed"):
        nativetest.import_report(
            rep, repo_root, kind="candidate", subject_sha256="a" * 64, arch="arm64"
        )


@pytest.mark.parametrize("kind", ["candidate", "final"])
@pytest.mark.parametrize("missing", ["details.html", "dss.html_dialog"])
def test_native_report_requires_html_view_review(
    tmp_path: Path, repo_root: Path, kind: str, missing: str
) -> None:
    report = _report(tmp_path, kind, "a" * 64)
    document = json.loads(report.read_text())
    document["checks"] = [check for check in document["checks"] if check["name"] != missing]
    report.write_text(json.dumps(document))
    with pytest.raises(IntegrityError, match="missing"):
        nativetest.import_report(
            report, repo_root, kind=kind, subject_sha256="a" * 64, arch="arm64"
        )


@pytest.mark.parametrize(
    "removed",
    [
        "libgetdss.dylib",
        "nested/libgetdss.dylib",
        "nested/LIBGETDSS.DYLIB",
        "cat/RealSky/plates.dat",
    ],
)
def test_removed_realsky_content_is_rejected(tmp_path: Path, removed: str) -> None:
    dist = _dist(tmp_path)
    path = dist / removed
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(MACHO if removed.lower().endswith(".dylib") else b"plate list")
    checks = {
        c.name: c
        for c in nativetest.structural_checks(_tools(), dist, inventory.scan(dist), "arm64")
    }
    assert checks["excluded_content_absent"].result == "fail"
    assert removed in checks["excluded_content_absent"].detail


def test_candidate_requires_online_dss_without_cdrom_library(tmp_path: Path) -> None:
    dist = _dist(tmp_path)
    (dist / "libgetdss.dylib").unlink(missing_ok=True)
    checks = nativetest.structural_checks(_tools(), dist, inventory.scan(dist), "arm64")
    assert all(check.result == "pass" for check in checks)


@pytest.mark.parametrize(
    "name", ["default-de441-1.bsp", "default-de441-2.bsp", "catoastro-planfit.bin"]
)
def test_primary_ephemerides_required_in_candidate(tmp_path: Path, name: str) -> None:
    dist = _dist(tmp_path)
    relative = "data/jpleph/" + name
    (dist / relative).unlink(missing_ok=True)
    checks = {
        c.name: c
        for c in nativetest.structural_checks(_tools(), dist, inventory.scan(dist), "arm64")
    }
    assert checks["required_files"].result == "fail"
    assert relative in checks["required_files"].detail


@pytest.mark.parametrize(
    "relative",
    [
        "libplan404.dylib",
        "nested/libplan404.dylib",
        "nested/libpasplan404.so.1",
        "nested/libplan404.dll",
        "nested/plan404/source.c",
    ],
)
def test_structural_checks_reject_removed_plan404(tmp_path: Path, relative: str) -> None:
    dist = _dist(tmp_path)
    old = dist / relative
    old.parent.mkdir(parents=True, exist_ok=True)
    old.write_text("obsolete component")
    results = {
        c.name: c
        for c in nativetest.structural_checks(_tools(), dist, inventory.scan(dist), "arm64")
    }
    assert results["excluded_content_absent"].result == "fail"
    assert relative in results["excluded_content_absent"].detail


def test_planet_picture_prompt_names_a_real_menu_route() -> None:
    """The 1.0.3 release asked testers to use "right-click a planet > show image", a
    menu item that does not exist; testers had to guess where the picture lives. The
    question must name the real routes: View > Solar System Information, and the
    planet thumbnail in the object Details pane."""
    question = nativetest.MANUAL_PROMPTS["xplanet.planet_image"]
    assert "show image" not in question.casefold()
    assert "Solar System Information" in question
    assert "Details" in question
