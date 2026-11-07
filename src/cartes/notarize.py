"""Apple notarization with resumable submissions and explicit acceptance."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from cartes.errors import CartesError, IntegrityError
from cartes.fsutil import atomic_write_json, sha256_file
from cartes.runner import Runner
from cartes.state import ReleaseState, now

WAIT_TIMEOUT = "2h"


def _json(stdout: str, what: str) -> dict[str, Any]:
    try:
        value = json.loads(stdout)
    except ValueError as exc:
        raise CartesError(f"notarytool {what} did not return JSON") from exc
    if not isinstance(value, dict):
        raise CartesError(f"notarytool {what} returned unexpected JSON")
    return value


def _notary(profile: str, *args: str) -> list[str]:
    return [
        "/usr/bin/xcrun",
        "notarytool",
        *args,
        "--keychain-profile",
        profile,
        "--output-format",
        "json",
    ]


def notarize(
    runner: Runner,
    state: ReleaseState,
    key: str,
    artifact: Path,
    profile: str,
    log_dir: Path,
    *,
    dry_run: bool = False,
) -> dict[str, str]:
    """Submit (or resume) artifact, wait, and require status Accepted.

    The submission ID is persisted before waiting so an interruption resumes the same
    submission instead of uploading a duplicate.
    """
    digest = sha256_file(artifact)
    subs = state.scratch().setdefault("notary", {})
    prior = subs.get(key)
    if prior and prior["sha256"] == digest:
        if prior.get("status") in ("Invalid", "Rejected"):
            raise IntegrityError(
                f"{artifact.name} was already rejected by Apple (submission {prior['id']}); "
                f"see {prior.get('log')}. Fix the cause and rebuild."
            )
        sub_id = prior["id"]
        state.doc.setdefault("history", []).append(
            {"at": now(), "event": f"resume notarization {key} {sub_id}"}
        )
        state.save()
    else:
        if dry_run:
            return {
                "artifact": artifact.name,
                "sha256": digest,
                "submission_id": "dry-run",
                "status": "dry-run",
            }
        res = runner.run(_notary(profile, "submit", str(artifact), "--no-wait"))
        sub_id = str(_json(res.stdout, "submit").get("id", ""))
        if not sub_id:
            raise CartesError("notarytool submit returned no submission id")
        subs[key] = {"sha256": digest, "id": sub_id, "submitted_at": now()}
        state.save()

    runner.run(_notary(profile, "wait", sub_id, "--timeout", WAIT_TIMEOUT), check=False)
    info = _json(runner.run(_notary(profile, "info", sub_id)).stdout, "info")
    status = str(info.get("status", ""))
    log_path = log_dir / f"notary-{key}-{sub_id}.json"
    log_res = runner.run(
        [
            "/usr/bin/xcrun",
            "notarytool",
            "log",
            sub_id,
            "--keychain-profile",
            profile,
            str(log_path),
        ],
        check=False,
    )
    subs[key].update({"status": status, "log": str(log_path) if log_res.returncode == 0 else ""})
    state.save()
    if status != "Accepted":
        raise IntegrityError(
            f"notarization of {artifact.name} ended with status "
            f"{status or 'unknown'!r} (submission {sub_id}); see {log_path}"
        )
    if log_res.returncode != 0 or not log_path.is_file():
        raise CartesError(f"could not retrieve notarization log for {sub_id}")
    log = json.loads(log_path.read_text())
    if log.get("status") != "Accepted" or log.get("sha256") not in (None, digest):
        raise IntegrityError(
            f"notarization log for {sub_id} does not confirm acceptance of these bytes"
        )
    # Keep only the nonsecret fields in the evidence copy.
    atomic_write_json(
        log_path,
        {
            k: log.get(k)
            for k in (
                "jobId",
                "status",
                "statusSummary",
                "archiveFilename",
                "uploadDate",
                "sha256",
                "issues",
            )
        },
    )
    return {
        "artifact": artifact.name,
        "sha256": digest,
        "submission_id": sub_id,
        "status": "Accepted",
    }


def staple(runner: Runner, path: Path) -> None:
    runner.run(["/usr/bin/xcrun", "stapler", "staple", str(path)])
    validate_staple(runner, path)


def validate_staple(runner: Runner, path: Path) -> None:
    res = runner.run(["/usr/bin/xcrun", "stapler", "validate", str(path)], check=False)
    if res.returncode != 0 or "worked" not in (res.stdout + res.stderr):
        raise IntegrityError(f"stapled ticket does not validate for {path}")
