"""Run real loopback TLS vectors inside the already checked throwaway build VM."""

from __future__ import annotations

import hashlib
import json
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import TYPE_CHECKING, Any

from cartes.errors import IntegrityError
from cartes.fsutil import atomic_write_json, sha256_file
from cartes.https_evidence import validate_pins, validate_report
from cartes.runner import Runner

if TYPE_CHECKING:
    from cartes.vm import Guest

PAYLOAD = b"immutable HTTPS validation fixture\n"
OUTAGE = b"deliberate HTTP500 fixture response\n" * 50
CASE_NAMES = (
    "all-500",
    "wrong-bytes-despite-success",
    "certificate-failure-despite-success",
    "outage-plus-correct",
    "hostname-failure-despite-success",
)


def _document(path: Path) -> dict[str, Any]:
    if path.is_symlink() or not path.is_file() or path.stat().st_size > 1048576:
        raise IntegrityError("missing or unsafe native HTTPS report: " + str(path))
    try:
        value = json.loads(path.read_text())
    except (ValueError, UnicodeError) as error:
        raise IntegrityError("unparsed native HTTPS report") from error
    if not isinstance(value, dict):
        raise IntegrityError("native HTTPS report is not an object")
    return value


def case_specs(ports: dict[str, int]) -> list[tuple[str, list[dict[str, Any]], bool, list[str]]]:
    if set(ports) != {"good", "bad", "wrong-host"} or any(
        type(port) is not int or not 0 < port < 65536 for port in ports.values()
    ):
        raise IntegrityError("invalid loopback TLS fixture ports")

    def endpoint(host: str, kind: str, route: str) -> dict[str, Any]:
        return {
            "url": "https://" + host + ":" + str(ports[kind]) + "/" + route,
            "sha256": hashlib.sha256(PAYLOAD).hexdigest(),
            "bytes": len(PAYLOAD),
        }

    correct = endpoint("localhost", "good", "correct")
    return [
        (
            CASE_NAMES[0],
            [endpoint("localhost", "good", "outage"), endpoint("127.0.0.1", "good", "outage")],
            False,
            ["unavailable", "unavailable"],
        ),
        (
            CASE_NAMES[1],
            [correct, endpoint("127.0.0.1", "good", "wrong-bytes")],
            False,
            ["verified", "wrong_bytes"],
        ),
        (
            CASE_NAMES[2],
            [correct, endpoint("127.0.0.1", "bad", "correct")],
            False,
            ["verified", "certificate_failure"],
        ),
        (
            CASE_NAMES[3],
            [endpoint("localhost", "good", "outage"), endpoint("127.0.0.1", "good", "correct")],
            True,
            ["unavailable", "verified"],
        ),
        (
            CASE_NAMES[4],
            [correct, endpoint("127.0.0.1", "wrong-host", "correct")],
            False,
            ["verified", "certificate_failure"],
        ),
    ]


def collect(
    runner: Runner,
    guest: Guest,
    source: Path,
    guest_output: Path,
    host_output: Path,
    pins_path: Path,
    log: Path,
) -> Path:
    """Preserve live and five negative-vector reports; never transfer fixture keys."""
    pins = _document(pins_path)
    validate_pins(pins)
    host_output.mkdir(parents=True, exist_ok=True)
    runner.run(guest.command(["/bin/mkdir", "-p", str(guest_output)]))
    expected_hash = sha256_file(pins_path)
    remote_hash = runner.run(
        guest.command(
            [
                "/usr/bin/python3",
                "-c",
                "import hashlib,sys; "
                "print(hashlib.sha256(open(sys.argv[1],'rb').read()).hexdigest())",
                str(source / "tests/https/expected.json"),
            ]
        )
    ).stdout.strip()
    if remote_hash != expected_hash:
        raise IntegrityError("native HTTPS fixture changed during build")
    live = host_output / "live.json"
    guest.get(runner, source / "build/https/native-report.json", live)
    validate_report(_document(live), pins, expected_hash)
    runner.run(
        guest.command(
            [
                "/bin/cp",
                str(source / "build/https/native-report.json"),
                str(guest_output / "live.json"),
            ]
        )
    )

    # Keys and certificates stay outside the exported evidence directory.
    fixtures = source.parent / "https-fixtures"
    runner.run(guest.command(["/bin/mkdir", "-p", str(fixtures)]))
    with tempfile.TemporaryDirectory(prefix="cartes-https-public-inputs-") as temporary:
        scratch = Path(temporary)

        def put_text(name: str, text: str) -> None:
            local = scratch / name
            local.write_text(text)
            guest.put(runner, local, fixtures / name)

        def openssl(args: list[str]) -> None:
            runner.run(guest.command(["/usr/bin/openssl", *args]), stdout_path=log)

        put_text(
            "ca.cnf",
            "[req]\ndistinguished_name=dn\nx509_extensions=v3_ca\nprompt=no\n"
            "[dn]\nCN=HTTPS fixture CA\n[v3_ca]\nbasicConstraints=critical,CA:TRUE\n"
            "keyUsage=critical,keyCertSign,cRLSign\nsubjectKeyIdentifier=hash\n",
        )
        openssl(
            [
                "req",
                "-x509",
                "-newkey",
                "rsa:2048",
                "-nodes",
                "-sha256",
                "-days",
                "1",
                "-config",
                str(fixtures / "ca.cnf"),
                "-keyout",
                str(fixtures / "ca.key"),
                "-out",
                str(fixtures / "ca.pem"),
            ]
        )
        for name, san in (("good", "DNS:localhost,IP:127.0.0.1"), ("wrong-host", "DNS:wrong.test")):
            put_text(
                name + ".ext",
                "basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\nsubjectAltName="
                + san
                + "\n",
            )
            openssl(
                [
                    "req",
                    "-new",
                    "-newkey",
                    "rsa:2048",
                    "-nodes",
                    "-subj",
                    "/CN=" + ("localhost" if name == "good" else "wrong.test"),
                    "-keyout",
                    str(fixtures / (name + ".key")),
                    "-out",
                    str(fixtures / (name + ".csr")),
                ]
            )
            openssl(
                [
                    "x509",
                    "-req",
                    "-in",
                    str(fixtures / (name + ".csr")),
                    "-CA",
                    str(fixtures / "ca.pem"),
                    "-CAkey",
                    str(fixtures / "ca.key"),
                    "-CAcreateserial",
                    "-days",
                    "1",
                    "-sha256",
                    "-extfile",
                    str(fixtures / (name + ".ext")),
                    "-out",
                    str(fixtures / (name + ".pem")),
                ]
            )
        put_text(
            "bad.cnf",
            "[req]\ndistinguished_name=dn\nx509_extensions=v3_leaf\nprompt=no\n[dn]\nCN=localhost\n[v3_leaf]\nbasicConstraints=critical,CA:FALSE\nsubjectAltName=DNS:localhost,IP:127.0.0.1\n",
        )
        openssl(
            [
                "req",
                "-x509",
                "-newkey",
                "rsa:2048",
                "-nodes",
                "-sha256",
                "-days",
                "1",
                "-config",
                str(fixtures / "bad.cnf"),
                "-keyout",
                str(fixtures / "bad.key"),
                "-out",
                str(fixtures / "bad.pem"),
            ]
        )

        cases: list[dict[str, Any]] = []
        with ThreadPoolExecutor(max_workers=1) as pool:
            server = pool.submit(
                runner.run,
                guest.command(
                    [
                        "/usr/bin/python3",
                        str(source / "tools/testing/https_fixture.py"),
                        str(fixtures),
                    ]
                ),
                check=False,
                timeout=610,
                stdout_path=log,
            )
            ready: dict[str, Any] | None = None
            for _ in range(40):
                available = runner.run(
                    guest.command(["/bin/test", "-f", str(fixtures / "ready.json")]), check=False
                )
                if available.returncode == 0:
                    guest.get(runner, fixtures / "ready.json", scratch / "ready.json")
                    ready = _document(scratch / "ready.json")
                    break
                if server.done():
                    raise IntegrityError("TLS fixture server exited before readiness")
                time.sleep(1)
            if ready is None:
                raise IntegrityError("TLS fixture server did not become ready")
            pid = ready.get("pid")
            if type(pid) is not int or not 1 < pid < 2147483648:
                raise IntegrityError("unparsed TLS fixture server PID")
            try:
                for name, endpoints, expected_pass, expected_states in case_specs(ready["ports"]):
                    input_name, report_name = name + "-pins.json", name + ".json"
                    local_input = host_output / input_name
                    atomic_write_json(
                        local_input, {"version": pins["version"], "endpoints": endpoints}
                    )
                    guest.put(runner, local_input, guest_output / input_name)
                    started = time.monotonic()
                    result = runner.run(
                        guest.command(
                            [
                                str(source / "build/https/MacOS/vectors"),
                                str(guest_output / input_name),
                                str(guest_output / report_name),
                                str(fixtures / "ca.pem"),
                            ]
                        ),
                        check=False,
                        timeout=240,
                        stdout_path=log,
                    )
                    guest.get(runner, guest_output / report_name, host_output / report_name)
                    raw = _document(host_output / report_name)
                    checked = validate_report(
                        raw,
                        _document(local_input),
                        sha256_file(local_input),
                        expected_pass=expected_pass,
                    )
                    states = [row["result"] for row in checked["endpoints"]]
                    if (
                        result.returncode != (0 if expected_pass else 1)
                        or states != expected_states
                    ):
                        raise IntegrityError("native HTTPS regression outcome differs: " + name)
                    for endpoint in checked["endpoints"]:
                        if endpoint["result"] == "unavailable":
                            for attempt in endpoint["attempts"]:
                                if (
                                    attempt["http_status"] != 500
                                    or attempt["response_headers"]
                                    .get("x-github-request-id", "")
                                    .strip()
                                    != "fixture-request-id"
                                    or bytes.fromhex(attempt["body_prefix"]) != OUTAGE[:512]
                                ):
                                    raise IntegrityError("native HTTPS failure diagnostics differ")
                    cases.append(
                        {
                            "name": name,
                            "result": "pass",
                            "expected_pass": expected_pass,
                            "states": states,
                            "input": input_name,
                            "report": report_name,
                            "elapsed_seconds": round(time.monotonic() - started, 2),
                        }
                    )
                    with log.open("a") as stream:
                        stream.write("PASS: native HTTPS regression " + name + "\n")
            finally:
                runner.run(
                    guest.command(
                        [
                            "/usr/bin/python3",
                            "-c",
                            "import os,signal,sys; p=int(sys.argv[1]); "
                            "assert p>1; os.kill(p,signal.SIGTERM)",
                            str(pid),
                        ]
                    ),
                    check=False,
                )
            if server.result().returncode != 0:
                raise IntegrityError("TLS fixture server did not shut down cleanly")
    result_path = host_output / "cases.json"
    atomic_write_json(result_path, {"schema_version": 1, "result": "pass", "cases": cases})
    guest.put(runner, result_path, guest_output / "cases.json")
    return result_path


def validate_export(directory: Path, pins_path: Path) -> dict[str, Any]:
    """Recheck the hash-checked VM export and every positive/negative observation."""
    pins = _document(pins_path)
    live = validate_report(_document(directory / "live.json"), pins, sha256_file(pins_path))
    document = _document(directory / "cases.json")
    rows = document.get("cases")
    if (
        document.get("schema_version") != 1
        or document.get("result") != "pass"
        or not isinstance(rows, list)
        or any(not isinstance(row, dict) for row in rows)
        or [row.get("name") for row in rows] != list(CASE_NAMES)
    ):
        raise IntegrityError("missing or incomplete native HTTPS regression results")
    for row in rows:
        name = row["name"]
        if (
            row.get("input") != name + "-pins.json"
            or row.get("report") != name + ".json"
            or row.get("result") != "pass"
            or row.get("expected_pass") is not (name == "outage-plus-correct")
        ):
            raise IntegrityError("unparsed native HTTPS regression evidence")
        input_path = directory / row["input"]
        checked = validate_report(
            _document(directory / row["report"]),
            _document(input_path),
            sha256_file(input_path),
            expected_pass=name == "outage-plus-correct",
        )
        if [item["result"] for item in checked["endpoints"]] != row.get("states"):
            raise IntegrityError("native HTTPS regression states differ")
    return {"result": "pass", "live": live, "cases": rows}
