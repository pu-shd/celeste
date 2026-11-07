from __future__ import annotations

import json
import plistlib
from pathlib import Path
from typing import Any

import pytest

from cartes import gatekeeper, inventory, notarize, sign
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file
from cartes.state import StateStore
from tests.fakes import FakeRunner

IDENT = "A" * 40
TEAM = "ABCDE12345"
MACHO = b"\xcf\xfa\xed\xfe" + b"\0" * 28


def _identities(team: str = TEAM, kind: str = "Developer ID Application") -> str:
    return (
        f'  1) {"B" * 40} "Apple Development: Someone ({TEAM})"\n'
        f'  2) {IDENT} "{kind}: Princeton University ({team})"\n'
        "     2 valid identities found\n"
    )


def test_identity_must_be_explicit_and_match_team() -> None:
    r = FakeRunner().on("/usr/bin/security", out=_identities())
    assert sign.validate_identity(r, IDENT, TEAM).startswith("Developer ID Application")
    with pytest.raises(IntegrityError, match="not a valid identity"):
        sign.validate_identity(r, "C" * 40, TEAM)
    with pytest.raises(IntegrityError, match="belongs to team"):
        sign.validate_identity(
            FakeRunner().on("/usr/bin/security", out=_identities(team="ZZZZZ99999")), IDENT, TEAM
        )
    with pytest.raises(IntegrityError, match="not a Developer ID"):
        sign.validate_identity(
            FakeRunner().on("/usr/bin/security", out=_identities(kind="Apple Development")),
            IDENT,
            TEAM,
        )


def _bundle(root: Path) -> Path:
    dist = root / "Cartes du Ciel"
    for app, exe in (("skychart.app", "skychart"), ("varobs.app", "varobs")):
        (dist / app / "Contents" / "MacOS").mkdir(parents=True)
        (dist / app / "Contents" / "MacOS" / exe).write_bytes(MACHO)
        with (dist / app / "Contents" / "Info.plist").open("wb") as fh:
            plistlib.dump({"CFBundleExecutable": exe}, fh)
    (dist / "skychart.app" / "Contents" / "Frameworks").mkdir()
    (dist / "skychart.app" / "Contents" / "Frameworks" / "libssl.3.dylib").write_bytes(MACHO)
    (dist / "libcalceph.dylib").write_bytes(MACHO)
    (dist / "data" / "planet").mkdir(parents=True)
    (dist / "data" / "planet" / "xplanet").write_bytes(MACHO)
    (dist / "data" / "planet" / "rgb.txt").write_text("not code")
    return dist


def test_signing_order_is_inside_out_without_deep(tmp_path: Path) -> None:
    dist = _bundle(tmp_path)
    r = FakeRunner().on("/usr/bin/codesign")
    order = sign.sign_tree(r, dist, inventory.scan(dist), IDENT, tmp_path / "ent.plist")
    assert order == [
        "skychart.app/Contents/Frameworks/libssl.3.dylib",
        "data/planet/xplanet",
        "libcalceph.dylib",
        "skychart.app",
        "varobs.app",
    ]
    assert not r.called("--deep")
    assert all("--timestamp" in c and "runtime" in c and IDENT in c for c in r.calls)
    dylib_call = r.called(str(dist / "libcalceph.dylib"))[0]
    assert "--entitlements" not in dylib_call
    assert "--entitlements" in r.called(str(dist / "skychart.app"))[0]


def _dv(team: str = TEAM, runtime: bool = True, ts: bool = True) -> str:
    return (
        "Executable=x\n"
        f"CodeDirectory v=20500 size=1 flags=0x{'10000(runtime)' if runtime else '0(none)'}\n"
        "Authority=Developer ID Application: Princeton University (ABCDE12345)\n"
        + ("Timestamp=Nov 7, 2026\n" if ts else "")
        + f"TeamIdentifier={team}\n"
    )


@pytest.mark.parametrize(
    "kwargs,problem",
    [
        ({"team": "ZZZZZ99999"}, "TeamIdentifier"),
        ({"runtime": False}, "hardened runtime"),
        ({"ts": False}, "timestamp"),
    ],
)
def test_signature_verification_failures(
    tmp_path: Path, kwargs: dict[str, Any], problem: str
) -> None:
    r = (
        FakeRunner()
        .on("/usr/bin/codesign", "--verify")
        .on("/usr/bin/codesign", "-dvv", err=_dv(**kwargs))
    )
    check = sign.verify_signature(r, tmp_path / "x", TEAM)
    assert check.result == "fail" and problem in check.detail


def test_invalid_signature_fails(tmp_path: Path) -> None:
    r = FakeRunner().on(
        "/usr/bin/codesign", "--verify", rc=1, err="a sealed resource is missing or invalid"
    )
    assert sign.verify_signature(r, tmp_path / "x", TEAM).result == "fail"
    good = (
        FakeRunner().on("/usr/bin/codesign", "--verify").on("/usr/bin/codesign", "-dvv", err=_dv())
    )
    assert sign.verify_signature(good, tmp_path / "x", TEAM).result == "pass"


# ------------------------------------------------------------------ notarization

SUB = "2efe2717-52ef-43a5-96dc-0797e4ca1041"


def _notary_runner(
    tmp_path: Path, status: str, artifact: Path, log_sha: str | None = None, wait_rc: int = 0
) -> FakeRunner:
    def log(argv: list[str]) -> tuple[int, str, str]:
        Path(argv[-1]).write_text(
            json.dumps(
                {
                    "jobId": SUB,
                    "status": status,
                    "sha256": log_sha or sha256_file(artifact),
                    "issues": None,
                    "developerId": "secret-ish",
                }
            )
        )
        return 0, "", ""

    return (
        FakeRunner()
        .on("/usr/bin/xcrun", "notarytool", "submit", out=json.dumps({"id": SUB}))
        .on("/usr/bin/xcrun", "notarytool", "wait", rc=wait_rc)
        .on("/usr/bin/xcrun", "notarytool", "info", out=json.dumps({"status": status}))
        .on("/usr/bin/xcrun", "notarytool", "log", fn=log)
    )


def _state(tmp_path: Path) -> StateStore:
    store = StateStore(tmp_path / "state", "4.3-5054-c1", "arm64")
    with store.open(create=True) as st:
        st.save()
    return store


def test_notarization_requires_accepted(tmp_path: Path) -> None:
    art = tmp_path / "app.zip"
    art.write_bytes(b"zip")
    store = _state(tmp_path)
    with store.open() as st:
        res = notarize.notarize(
            _notary_runner(tmp_path, "Accepted", art), st, "app", art, "cartes-notary", tmp_path
        )
    assert res == {
        "artifact": "app.zip",
        "sha256": sha256_file(art),
        "submission_id": SUB,
        "status": "Accepted",
    }
    saved = json.loads((tmp_path / f"notary-app-{SUB}.json").read_text())
    assert "developerId" not in saved


@pytest.mark.parametrize("status", ["Invalid", "Rejected", "In Progress", ""])
def test_notarization_non_accepted_fails_even_with_exit_zero(tmp_path: Path, status: str) -> None:
    art = tmp_path / "app.zip"
    art.write_bytes(b"zip")
    with _state(tmp_path).open() as st, pytest.raises(IntegrityError, match="ended with status"):
        notarize.notarize(_notary_runner(tmp_path, status, art), st, "app", art, "p", tmp_path)


def test_notarization_log_for_other_bytes_fails(tmp_path: Path) -> None:
    art = tmp_path / "app.zip"
    art.write_bytes(b"zip")
    with _state(tmp_path).open() as st, pytest.raises(IntegrityError, match="these bytes"):
        notarize.notarize(
            _notary_runner(tmp_path, "Accepted", art, log_sha="f" * 64),
            st,
            "app",
            art,
            "p",
            tmp_path,
        )


def test_interrupted_notarization_resumes_without_resubmitting(tmp_path: Path) -> None:
    art = tmp_path / "app.zip"
    art.write_bytes(b"zip")
    store = _state(tmp_path)
    interrupted = _notary_runner(tmp_path, "Accepted", art).on(
        "/usr/bin/xcrun",
        "notarytool",
        "wait",
        fn=lambda a: (_ for _ in ()).throw(KeyboardInterrupt()),
    )
    with pytest.raises(KeyboardInterrupt), store.open() as st:
        notarize.notarize(interrupted, st, "app", art, "p", tmp_path)
    resumed = _notary_runner(tmp_path, "Accepted", art)
    with store.open() as st:
        notarize.notarize(resumed, st, "app", art, "p", tmp_path)
    assert not resumed.called("submit")
    assert resumed.called("wait", SUB)


def test_changed_artifact_is_resubmitted_and_rejected_is_final(tmp_path: Path) -> None:
    art = tmp_path / "app.zip"
    art.write_bytes(b"zip")
    store = _state(tmp_path)
    with store.open() as st, pytest.raises(IntegrityError):
        notarize.notarize(_notary_runner(tmp_path, "Invalid", art), st, "app", art, "p", tmp_path)
    again = _notary_runner(tmp_path, "Accepted", art)
    with store.open() as st, pytest.raises(IntegrityError, match="already rejected"):
        notarize.notarize(again, st, "app", art, "p", tmp_path)
    assert not again.calls
    art.write_bytes(b"fixed zip")
    fixed = _notary_runner(tmp_path, "Accepted", art)
    with store.open() as st:
        notarize.notarize(fixed, st, "app", art, "p", tmp_path)
    assert fixed.called("submit")


def test_missing_staple_fails(tmp_path: Path) -> None:
    r = FakeRunner().on(
        "/usr/bin/xcrun", "stapler", "validate", rc=65, err="does not have a ticket stapled to it"
    )
    with pytest.raises(IntegrityError, match="does not validate"):
        notarize.validate_staple(r, tmp_path / "x.dmg")
    ok = FakeRunner().on("/usr/bin/xcrun", "stapler", out="The validate action worked!")
    notarize.validate_staple(ok, tmp_path / "x.dmg")


@pytest.mark.parametrize(
    "rc,text,result",
    [
        (0, "x.app: accepted\nsource=Notarized Developer ID\n", "pass"),
        (0, "x.app: accepted\nsource=Developer ID\n", "fail"),
        (3, "x.app: rejected\nsource=Unnotarized Developer ID\n", "fail"),
        (0, "", "fail"),
    ],
)
def test_gatekeeper(tmp_path: Path, rc: int, text: str, result: str) -> None:
    r = FakeRunner().on("/usr/sbin/spctl", rc=rc, err=text)
    assert gatekeeper.assess(r, tmp_path / "x.app", kind="execute").result == result
