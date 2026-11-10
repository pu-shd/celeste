"""Synthetic HTTPS evidence; no certificates, payloads, or external services."""

from __future__ import annotations

import copy
import hashlib
import io
import json
import tarfile
import tempfile
from pathlib import Path
from typing import Any

from cartes.https_native import CASE_NAMES


def pins() -> dict[str, Any]:
    return {
        "version": "3.5.9",
        "endpoints": [
            {"url": "https://first.invalid/fixed", "sha256": "a" * 64, "bytes": 4},
            {"url": "https://second.invalid/fixed", "sha256": "b" * 64, "bytes": 5},
        ],
    }


def write(path: Path, value: dict[str, Any]) -> str:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, indent=2) + "\n")
    return hashlib.sha256(path.read_bytes()).hexdigest()


def report(config: dict[str, Any], fixture_hash: str, states: list[str]) -> dict[str, Any]:
    endpoints = []
    for pin, state in zip(config["endpoints"], states, strict=True):
        attempt: dict[str, Any] = {
            "attempt": 1,
            "http_status": 200,
            "transport_ok": True,
            "certificate_attempted": True,
            "certificate_verified": True,
            "certificate_status": 0,
            "socket_error": 0,
            "tls_error": "",
            "response_headers": {"server": "fixture"},
            "body_prefix": "6162",
            "body_prefix_encoding": "hex",
            "received_bytes": pin["bytes"],
            "received_sha256": pin["sha256"],
            "result": state,
        }
        if state in {"unavailable", "certificate_failure"}:
            attempt.pop("received_bytes")
            attempt.pop("received_sha256")
            attempt["http_status"] = 500 if state == "unavailable" else 0
        if state == "certificate_failure":
            attempt.update(
                certificate_verified=False,
                certificate_status=18,
                transport_ok=False,
                socket_error=10091,
            )
        if state == "wrong_bytes":
            attempt["received_sha256"] = "d" * 64
        attempts = [attempt]
        if state == "unavailable":
            attempts = [{**copy.deepcopy(attempt), "attempt": n} for n in range(1, 5)]
        endpoints.append(
            {
                "url": pin["url"],
                "expected_sha256": pin["sha256"],
                "expected_bytes": pin["bytes"],
                "result": state,
                "attempts": attempts,
            }
        )
    passed = "verified" in states and not {"wrong_bytes", "certificate_failure"}.intersection(
        states
    )
    return {
        "schema_version": 1,
        "fixture_sha256": fixture_hash,
        "ca_bundle_sha256": "c" * 64,
        "runtime_version": "OpenSSL 3.5.9 fixture",
        "checks": 12,
        "result": "pass" if passed else "fail",
        "errors": [] if passed else ["expected rejection"],
        "endpoints": endpoints,
    }


def write_export(directory: Path) -> Path:
    config = pins()
    pin_path = directory / "pins.json"
    digest = write(pin_path, config)
    write(directory / "live.json", report(config, digest, ["verified", "verified"]))
    states = [
        ["unavailable", "unavailable"],
        ["verified", "wrong_bytes"],
        ["verified", "certificate_failure"],
        ["unavailable", "verified"],
        ["verified", "certificate_failure"],
    ]
    cases = []
    for name, outcomes in zip(CASE_NAMES, states, strict=True):
        digest = write(directory / (name + "-pins.json"), config)
        write(directory / (name + ".json"), report(config, digest, outcomes))
        cases.append(
            {
                "name": name,
                "result": "pass",
                "expected_pass": name == "outage-plus-correct",
                "states": outcomes,
                "input": name + "-pins.json",
                "report": name + ".json",
                "elapsed_seconds": 170
                if name == "all-500"
                else 85
                if name == "outage-plus-correct"
                else 1,
            }
        )
    write(directory / "cases.json", {"schema_version": 1, "result": "pass", "cases": cases})
    return pin_path


def add_to_tar(archive: tarfile.TarFile) -> None:
    with tempfile.TemporaryDirectory(prefix="https-world-") as scratch:
        folder = Path(scratch)
        write_export(folder)
        for file in sorted(folder.glob("*.json")):
            content = file.read_bytes()
            entry = tarfile.TarInfo("native-tests/https/" + file.name)
            entry.size = len(content)
            archive.addfile(entry, io.BytesIO(content))
