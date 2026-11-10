"""Recheck native HTTPS observations against the pinned source fixture."""

from __future__ import annotations

import re
from typing import Any, cast
from urllib.parse import urlsplit

from cartes.errors import IntegrityError

SHA256 = re.compile(r"[0-9a-f]{64}")
HEX = re.compile(r"[0-9a-fA-F]*")
HEADERS = {
    "server",
    "x-github-request-id",
    "retry-after",
    "content-type",
    "content-length",
    "date",
    "via",
    "x-cache",
    "x-served-by",
}


def _require(condition: bool, message: str) -> None:
    if not condition:
        raise IntegrityError("invalid native HTTPS evidence: " + message)


def _sha(value: Any) -> bool:
    return isinstance(value, str) and SHA256.fullmatch(value) is not None


def validate_pins(pins: dict[str, Any]) -> list[dict[str, Any]]:
    endpoints = pins.get("endpoints")
    _require(isinstance(pins.get("version"), str) and bool(pins["version"]), "missing runtime pin")
    _require(isinstance(endpoints, list) and 2 <= len(endpoints) <= 3, "endpoint count")
    endpoints = cast(list[dict[str, Any]], endpoints)
    hosts: set[str] = set()
    result: list[dict[str, Any]] = []
    for pin in endpoints:
        _require(isinstance(pin, dict), "unparsed endpoint pin")
        url = pin.get("url")
        _require(isinstance(url, str) and all(ord(c) > 32 for c in url), "unsafe URL")
        url = cast(str, url)
        try:
            parsed = urlsplit(url)
            host, port = parsed.hostname, parsed.port
        except ValueError as error:
            raise IntegrityError("invalid native HTTPS endpoint URL") from error
        _require(
            parsed.scheme == "https"
            and bool(host)
            and parsed.username is None
            and parsed.password is None
            and not parsed.fragment
            and (port is None or 0 < port < 65536),
            "credential-free HTTPS URL required",
        )
        _require(host not in hosts, "endpoint hosts are not independent")
        hosts.add(str(host))
        _require(_sha(pin.get("sha256")), "missing payload SHA256")
        _require(type(pin.get("bytes")) is int and 0 < pin["bytes"] <= 1048576, "payload size")
        result.append(pin)
    return result


def _attempt(attempt: dict[str, Any], pin: dict[str, Any], number: int) -> str:
    _require(
        type(attempt.get("attempt")) is int and attempt["attempt"] == number, "attempt sequence"
    )
    status = attempt.get("http_status")
    _require(type(status) is int and (status == 0 or 100 <= status <= 599), "HTTP status")
    status = cast(int, status)
    for field in ("transport_ok", "certificate_attempted", "certificate_verified"):
        _require(type(attempt.get(field)) is bool, "missing " + field)
    verified = attempt["certificate_verified"]
    observed = attempt["certificate_attempted"]
    certificate = attempt.get("certificate_status")
    _require(
        (observed and type(certificate) is int and certificate >= 0)
        or (not observed and certificate is None and not verified),
        "unparsed certificate result",
    )
    _require(not verified or (observed and certificate == 0), "inconsistent certificate result")
    _require(type(attempt.get("socket_error")) is int, "missing socket result")
    _require(isinstance(attempt.get("tls_error"), str), "missing TLS diagnostic")
    headers = attempt.get("response_headers")
    _require(isinstance(headers, dict), "missing response headers")
    headers = cast(dict[str, Any], headers)
    _require(
        all(
            key in HEADERS and isinstance(value, str) and len(value) <= 2048
            for key, value in headers.items()
        ),
        "unparsed or unexpected response header",
    )
    prefix = attempt.get("body_prefix")
    _require(
        isinstance(prefix, str)
        and len(prefix) <= 1024
        and len(prefix) % 2 == 0
        and HEX.fullmatch(prefix) is not None
        and attempt.get("body_prefix_encoding") == "hex",
        "unparsed or oversized response body prefix",
    )
    _require(not attempt["transport_ok"] or status >= 100, "unparsed HTTP response")
    if (observed and not verified) or (attempt["transport_ok"] and not verified):
        state = "certificate_failure"
    elif status == 200:
        _require(type(attempt.get("received_bytes")) is int, "missing received size")
        _require(_sha(attempt.get("received_sha256")), "missing received SHA256")
        exact = (
            attempt["received_bytes"] == pin["bytes"]
            and attempt["received_sha256"] == pin["sha256"]
        )
        state = "verified" if verified and attempt["transport_ok"] and exact else "wrong_bytes"
    else:
        state = "unavailable"
    _require(attempt.get("result") == state, "attempt outcome differs from its observations")
    return state


def validate_report(
    report: dict[str, Any], pins: dict[str, Any], fixture_sha256: str, *, expected_pass: bool = True
) -> dict[str, Any]:
    """Reject missing/mismatched observations and recompute the complete endpoint gate."""
    try:
        expected = validate_pins(pins)
        _require(_sha(fixture_sha256), "unparsed fixture identity")
        _require(report.get("schema_version") == 1, "schema version")
        _require(report.get("fixture_sha256") == fixture_sha256, "fixture identity differs")
        _require(_sha(report.get("ca_bundle_sha256")), "missing public trust-bundle identity")
        runtime = report.get("runtime_version")
        _require(
            isinstance(runtime, str) and runtime.startswith("OpenSSL " + pins["version"] + " "),
            "runtime version differs",
        )
        _require(type(report.get("checks")) is int and report["checks"] > 0, "empty checks")
        errors = report.get("errors")
        _require(isinstance(errors, list) and all(isinstance(e, str) for e in errors), "errors")
        rows = report.get("endpoints")
        _require(isinstance(rows, list) and len(rows) == len(expected), "missing endpoint result")
        rows = cast(list[dict[str, Any]], rows)
        states: list[str] = []
        normalized: list[dict[str, Any]] = []
        for row, pin in zip(rows, expected, strict=True):
            _require(isinstance(row, dict), "unparsed endpoint result")
            _require(
                row.get("url") == pin["url"]
                and row.get("expected_sha256") == pin["sha256"]
                and type(row.get("expected_bytes")) is int
                and row["expected_bytes"] == pin["bytes"],
                "endpoint pin differs",
            )
            attempts = row.get("attempts")
            _require(
                isinstance(attempts, list) and 1 <= len(attempts) <= 4, "empty attempt results"
            )
            attempts = cast(list[dict[str, Any]], attempts)
            outcomes = []
            for number, attempt in enumerate(attempts, 1):
                _require(isinstance(attempt, dict), "unparsed attempt")
                outcomes.append(_attempt(attempt, pin, number))
            _require(
                all(s == "unavailable" for s in outcomes[:-1]), "continued after a final outcome"
            )
            state = outcomes[-1]
            _require(state != "unavailable" or len(attempts) == 4, "retry bound was skipped")
            _require(row.get("result") == state, "endpoint outcome differs")
            states.append(state)
            normalized.append({"url": pin["url"], "result": state, "attempts": attempts})
        passed = "verified" in states and not {"wrong_bytes", "certificate_failure"}.intersection(
            states
        )
        _require(report.get("result") == ("pass" if passed else "fail"), "overall outcome differs")
        _require(bool(errors) != passed, "overall errors differ from the outcome")
        _require(passed == expected_pass, "required endpoint gate did not match expectation")
        return {
            "result": "pass" if passed else "fail",
            "runtime_version": runtime,
            "fixture_sha256": fixture_sha256,
            "ca_bundle_sha256": report["ca_bundle_sha256"],
            "endpoints": normalized,
        }
    except (KeyError, TypeError, ValueError) as error:
        raise IntegrityError("unparsed native HTTPS evidence") from error
