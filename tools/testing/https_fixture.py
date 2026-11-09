# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Loopback-only TLS fixtures; certificates exist solely in the throwaway guest."""

from __future__ import annotations

import json
import os
import signal
import ssl
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

PAYLOAD = b"immutable HTTPS validation fixture\n"
OUTAGE = b"deliberate HTTP500 fixture response\n" * 50


class Handler(BaseHTTPRequestHandler):
    def log_message(self, format: str, *args: object) -> None:
        pass

    def do_GET(self) -> None:
        status = 200
        if self.path == "/outage":
            status, body = 500, OUTAGE
        elif self.path == "/wrong-bytes":
            body = b"wrong pinned bytes\n"
        elif self.path == "/correct":
            body = PAYLOAD
        else:
            status, body = 404, b"unknown fixture\n"
        self.send_response(status)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("X-GitHub-Request-Id", "fixture-request-id")
        self.end_headers()
        self.wfile.write(body)


def main() -> int:
    root = Path(sys.argv[1]).resolve(strict=True)
    stopped = threading.Event()
    signal.signal(signal.SIGTERM, lambda _number, _frame: stopped.set())
    servers: list[ThreadingHTTPServer] = []
    ports: dict[str, int] = {}
    try:
        for name in ("good", "bad", "wrong-host"):
            context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
            context.minimum_version = ssl.TLSVersion.TLSv1_2
            context.load_cert_chain(str(root / (name + ".pem")), str(root / (name + ".key")))
            server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
            server.socket = context.wrap_socket(server.socket, server_side=True)
            servers.append(server)
            ports[name] = server.server_port
            threading.Thread(target=server.serve_forever, daemon=True).start()
        temporary = root / "ready.tmp"
        temporary.write_text(json.dumps({"pid": os.getpid(), "ports": ports}) + "\n")
        temporary.replace(root / "ready.json")
        stopped.wait(600)
    finally:
        for server in servers:
            server.shutdown()
            server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
