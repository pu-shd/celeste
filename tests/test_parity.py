"""Source-import parity is separate from the byte-exact release gates."""

from pathlib import Path

import pytest

from cartes import parity
from tests.fakes import FakeRunner


def trees(tmp_path: Path) -> tuple[Path, Path]:
    baseline, candidate = tmp_path / "baseline", tmp_path / "candidate"
    for root, timestamp in ((baseline, b"old"), (candidate, b"new")):
        root.mkdir()
        (root / "program").write_bytes(b"\xcf\xfa\xed\xfe" + timestamp)
        (root / "program").chmod(0o755)
        (root / "data").write_bytes(b"unchanged")
        (root / "data").chmod(0o644)
        (root / "link").symlink_to("data")
    return baseline, candidate


def runner() -> FakeRunner:
    return (
        FakeRunner()
        .on("/usr/bin/lipo", "-archs", fn=lambda a: (0, "arm64\n", ""))
        .on(
            "/usr/bin/otool",
            "-L",
            fn=lambda a: (
                0,
                f"{a[-1]}:\n\t/usr/lib/libSystem.B.dylib "
                "(compatibility version 1.0.0, current version 1351.0.0)\n",
                "",
            ),
        )
    )


def test_timestamp_hash_difference_is_explicit(tmp_path: Path) -> None:
    baseline, candidate = trees(tmp_path)
    report = parity.compare(runner(), baseline, candidate)
    assert report["result"] == "pass"
    assert report["differences"] == []
    assert report["expected_macho_hash_differences"] == ["program"]
    assert report["macho"]["program"]["architecture"] == ["arm64"]
    assert report["non_macho_files"] == 1


@pytest.mark.parametrize("change", ["missing", "extra", "mode", "data", "kind", "target", "macho"])
def test_every_other_manifest_difference_fails(tmp_path: Path, change: str) -> None:
    baseline, candidate = trees(tmp_path)
    if change == "missing":
        (candidate / "program").unlink()
    elif change == "extra":
        (candidate / "extra").write_text("unexpected")
    elif change == "mode":
        (candidate / "program").chmod(0o644)
    elif change == "data":
        (candidate / "data").write_text("changed")
    elif change == "kind":
        (candidate / "data").unlink()
        (candidate / "data").mkdir()
    elif change == "target":
        (candidate / "link").unlink()
        (candidate / "link").symlink_to("program")
    else:
        (candidate / "program").write_text("no longer Mach-O")
    report = parity.compare(runner(), baseline, candidate)
    assert report["result"] == "fail"
    assert report["differences"]


@pytest.mark.parametrize("output", ["", "arm64 x86_64\n", "x86_64\n"])
def test_only_arm64_is_accepted(tmp_path: Path, output: str) -> None:
    baseline, candidate = trees(tmp_path)
    fake = runner()
    fake.rules.insert(0, (("/usr/bin/lipo", "-archs"), lambda a: (0, output, "")))
    report = parity.compare(fake, baseline, candidate)
    assert report["result"] == "fail"
    assert any("architecture" in d for d in report["differences"])


def test_changed_library_version_fails(tmp_path: Path) -> None:
    baseline, candidate = trees(tmp_path)
    fake = runner()
    fake.rules.insert(
        0,
        (
            ("/usr/bin/otool", "-L"),
            lambda a: (
                0,
                f"{a[-1]}:\n\t/usr/lib/libSystem.B.dylib (compatibility version 1.0.0, "
                f"current version {'1.0.0' if 'baseline' in a[-1] else '2.0.0'})\n",
                "",
            ),
        ),
    )
    report = parity.compare(fake, baseline, candidate)
    assert report["result"] == "fail"
    assert any("libraries" in d for d in report["differences"])


@pytest.mark.parametrize("output", ["", "header only:\n", "bad:\n nonsense\n"])
def test_missing_or_unparsed_library_output_fails(tmp_path: Path, output: str) -> None:
    baseline, candidate = trees(tmp_path)
    fake = runner()
    fake.rules.insert(0, (("/usr/bin/otool", "-L"), lambda a: (0, output, "")))
    report = parity.compare(fake, baseline, candidate)
    assert report["result"] == "fail"
    assert report["differences"]


def test_empty_trees_never_pass(tmp_path: Path) -> None:
    baseline, candidate = tmp_path / "baseline", tmp_path / "candidate"
    baseline.mkdir()
    candidate.mkdir()
    report = parity.compare(runner(), baseline, candidate)
    assert report["result"] == "fail"
    assert report["differences"]


@pytest.mark.parametrize("same", [True, False])
def test_weak_library_marker_is_parsed_and_compared(tmp_path: Path, same: bool) -> None:
    baseline, candidate = trees(tmp_path)
    fake = runner()

    def otool(args: list[str]) -> tuple[int, str, str]:
        weak = ", weak" if same or "baseline" in args[-1] else ""
        return (
            0,
            (
                f"{args[-1]}:\n\t/usr/lib/libSystem.B.dylib "
                f"(compatibility version 1.0.0, current version 1.0.0{weak})\n"
            ),
            "",
        )

    fake.on("/usr/bin/otool", "-L", fn=otool)
    report = parity.compare(fake, baseline, candidate)
    assert report["result"] == ("pass" if same else "fail")
