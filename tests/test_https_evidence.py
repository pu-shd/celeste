from __future__ import annotations

import copy
from typing import Any

import pytest

from cartes.errors import IntegrityError
from cartes.https_evidence import validate_report

FIXTURE_HASH = "f" * 64


def fixtures() -> tuple[dict[str, Any], dict[str, Any]]:
    pins: dict[str, Any] = {
        "version": "3.5.9",
        "endpoints": [
            {"url": "https://first.invalid/fixed", "sha256": "a" * 64, "bytes": 4},
            {"url": "https://second.invalid/fixed", "sha256": "b" * 64, "bytes": 5},
        ],
    }
    rows: list[dict[str, Any]] = []
    for pin in pins["endpoints"]:
        rows.append(
            {
                "url": pin["url"],
                "expected_sha256": pin["sha256"],
                "expected_bytes": pin["bytes"],
                "result": "verified",
                "attempts": [
                    {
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
                        "result": "verified",
                    }
                ],
            }
        )
    report = {
        "schema_version": 1,
        "fixture_sha256": FIXTURE_HASH,
        "ca_bundle_sha256": "c" * 64,
        "runtime_version": "OpenSSL 3.5.9 fixture",
        "checks": 12,
        "result": "pass",
        "errors": [],
        "endpoints": rows,
    }
    return pins, report


def outage(row: dict[str, Any]) -> None:
    attempt = row["attempts"][0]
    attempt.update(http_status=500, result="unavailable", body_prefix="35" * 512)
    attempt.pop("received_bytes")
    attempt.pop("received_sha256")
    row["result"] = "unavailable"
    row["attempts"] = [{**copy.deepcopy(attempt), "attempt": n} for n in range(1, 5)]


def test_verified_endpoints_and_partial_outages_are_rechecked() -> None:
    pins, report = fixtures()
    result = validate_report(report, pins, FIXTURE_HASH)
    assert result["result"] == "pass" and len(result["endpoints"]) == 2
    outage(report["endpoints"][0])
    assert validate_report(report, pins, FIXTURE_HASH)["result"] == "pass"


def test_all_outages_fail_even_when_the_report_claims_success() -> None:
    pins, report = fixtures()
    for row in report["endpoints"]:
        outage(row)
    with pytest.raises(IntegrityError):
        validate_report(report, pins, FIXTURE_HASH)
    report.update(result="fail", errors=["no verified endpoint"])
    assert validate_report(report, pins, FIXTURE_HASH, expected_pass=False)["result"] == "fail"


@pytest.mark.parametrize(
    "field,value",
    [
        ("received_sha256", "d" * 64),
        ("received_bytes", 999),
        ("certificate_verified", False),
        ("certificate_status", 62),
    ],
)
def test_bad_bytes_or_certificate_evidence_cannot_hide_behind_another_success(
    field: str, value: Any
) -> None:
    pins, report = fixtures()
    report["endpoints"][0]["attempts"][0][field] = value
    with pytest.raises(IntegrityError):
        validate_report(report, pins, FIXTURE_HASH)


@pytest.mark.parametrize(
    "change",
    [
        "empty",
        "missing_endpoint",
        "missing_attempt",
        "missing_tls",
        "oversize_body",
        "unknown_result",
        "wrong_fixture",
        "wrong_runtime",
        "duplicate_host",
        "boolean_status",
    ],
)
def test_missing_malformed_or_unrelated_results_fail_closed(change: str) -> None:
    pins, report = fixtures()
    attempt = report["endpoints"][0]["attempts"][0]
    if change == "empty":
        report["endpoints"] = []
    elif change == "missing_endpoint":
        report["endpoints"].pop()
    elif change == "missing_attempt":
        report["endpoints"][0]["attempts"] = []
    elif change == "missing_tls":
        attempt.pop("certificate_verified")
    elif change == "oversize_body":
        attempt["body_prefix"] = "00" * 513
    elif change == "unknown_result":
        attempt["result"] = "skipped"
    elif change == "wrong_fixture":
        report["fixture_sha256"] = "0" * 64
    elif change == "wrong_runtime":
        report["runtime_version"] = "OpenSSL 3.0.0 fixture"
    elif change == "duplicate_host":
        pins["endpoints"][1]["url"] = pins["endpoints"][0]["url"]
    elif change == "boolean_status":
        attempt["http_status"] = True
    with pytest.raises(IntegrityError):
        validate_report(report, pins, FIXTURE_HASH)
