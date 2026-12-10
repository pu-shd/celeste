"""RFB client used to drive the native-test VM display."""

from __future__ import annotations

import socket
import struct
import threading
from collections.abc import Callable

import numpy as np
import pytest

from cartes import vnc
from cartes.errors import IntegrityError


def test_des_matches_fips_vector() -> None:
    key = bytes.fromhex("133457799BBCDFF1")
    assert vnc.des_encrypt_block(key, bytes.fromhex("0123456789ABCDEF")).hex() == (
        "85e813540f0ab405"
    )


def test_vnc_auth_mirrors_password_bits() -> None:
    """RFB keys DES with each password byte bit-reversed (0x01 -> 0x80)."""
    challenge = bytes(range(16))
    mirrored = bytes(int(f"{b:08b}"[::-1], 2) for b in b"secret\0\0")
    expected = vnc.des_encrypt_block(mirrored, challenge[:8]) + vnc.des_encrypt_block(
        mirrored, challenge[8:]
    )
    assert vnc.vnc_auth_response("secret", challenge) == expected
    with pytest.raises(IntegrityError):
        vnc.vnc_auth_response("secret", b"short")


def test_parse_url_accepts_only_loopback() -> None:
    endpoint = vnc.parse_url("vnc://:apple-pear-plum@127.0.0.1:50481")
    assert endpoint == vnc.Endpoint("127.0.0.1", 50481, "apple-pear-plum")
    for bad in ("vnc://:pw@192.168.64.3:5900", "http://:pw@127.0.0.1:1", "vnc://127.0.0.1:1"):
        with pytest.raises(IntegrityError):
            vnc.parse_url(bad)


def test_command_key_is_alt_l() -> None:
    """Virtualization.framework maps X11 Alt_L to Command and Meta_L to Option.

    Probed on a macOS 27 guest: Alt_L+A selected all text, Meta_L+A typed "å" and
    Super_L+A typed a plain "a", so sending Meta_L for Command never quits the app.
    """
    assert vnc.keysym("cmd") == 0xFFE9
    assert vnc.keysym("option") == 0xFFE7
    assert vnc.keysym("q") == ord("q")
    with pytest.raises(ValueError):
        vnc.keysym("hyper-space")


class FakeServer:
    """A one-connection RFB 3.8 server that records client messages."""

    def __init__(self, script: Callable[[socket.socket, FakeServer], None]) -> None:
        self.listener = socket.socket()
        self.listener.bind(("127.0.0.1", 0))
        self.listener.listen(1)
        self.port = self.listener.getsockname()[1]
        self.received: list[bytes] = []
        self.error: BaseException | None = None
        self.thread = threading.Thread(target=self._serve, args=(script,), daemon=True)
        self.thread.start()

    def _serve(self, script: Callable[[socket.socket, FakeServer], None]) -> None:
        conn, _ = self.listener.accept()
        try:
            script(conn, self)
        except BaseException as error:  # surfaced by the test
            self.error = error
        finally:
            conn.close()
            self.listener.close()

    @staticmethod
    def recv(conn: socket.socket, size: int) -> bytes:
        data = b""
        while len(data) < size:
            chunk = conn.recv(size - len(data))
            if not chunk:
                raise ConnectionError("client closed")
            data += chunk
        return data


def _handshake(conn: socket.socket, server: FakeServer, width: int, height: int) -> None:
    conn.sendall(b"RFB 003.008\n")
    assert server.recv(conn, 12) == b"RFB 003.008\n"
    conn.sendall(b"\x01\x02")  # one security type: VNC authentication
    assert server.recv(conn, 1) == b"\x02"
    challenge = bytes(range(16))
    conn.sendall(challenge)
    assert server.recv(conn, 16) == vnc.vnc_auth_response("pw", challenge)
    conn.sendall(struct.pack(">I", 0))
    assert server.recv(conn, 1) == b"\x01"  # shared
    conn.sendall(struct.pack(">HH", width, height) + bytes(16) + struct.pack(">I", 2) + b"vm")
    server.received.append(server.recv(conn, 20))  # SetPixelFormat
    head = server.recv(conn, 4)
    (count,) = struct.unpack(">2xH", head)
    server.received.append(head + server.recv(conn, 4 * count))  # SetEncodings


def test_client_declares_desktop_size_and_reads_raw_frames() -> None:
    """Without the DesktopSize pseudo-encodings the Virtualization.framework VNC server
    hit an internal assertion and took the whole VM down; the client must offer them."""

    def script(conn: socket.socket, server: FakeServer) -> None:
        _handshake(conn, server, 4, 2)
        request = server.recv(conn, 10)
        assert request[0] == 3 and request[1] == 0  # full, non-incremental update
        pixels = bytes([10, 20, 30, 0] * 8)  # BGRX
        resize = struct.pack(">HHHHi", 0, 0, 4, 2, -308) + b"\x01\x00\x00\x00" + bytes(16)
        raw = struct.pack(">HHHHi", 0, 0, 4, 2, 0) + pixels
        conn.sendall(b"\x02" + struct.pack(">BxH", 0, 2) + resize + raw)
        server.received.append(server.recv(conn, 8))  # key event
        server.received.append(server.recv(conn, 6))  # pointer event

    server = FakeServer(script)
    with vnc.VNCClient(vnc.Endpoint("127.0.0.1", server.port, "pw")) as client:
        frame = client.capture()
        client.key("cmd", True)
        client.pointer(3, 1, 1)
    server.thread.join(5)
    assert server.error is None
    assert frame.shape == (2, 4, 3)
    assert (frame == np.array([30, 20, 10], dtype=np.uint8)).all()
    pixel_format, encodings, key, pointer = server.received
    assert pixel_format[4] == 32 and pixel_format[7] == 1  # 32 bpp, true colour
    assert set(struct.unpack(">3i", encodings[4:])) == {0, -223, -308}
    assert struct.unpack(">BBxxI", key) == (4, 1, 0xFFE9)
    assert struct.unpack(">BBHH", pointer) == (5, 1, 3, 1)


def test_client_rejects_refusal_and_bad_auth() -> None:
    def refuse(conn: socket.socket, server: FakeServer) -> None:
        conn.sendall(b"RFB 003.008\n")
        server.recv(conn, 12)
        conn.sendall(b"\x00" + struct.pack(">I", 4) + b"busy")

    server = FakeServer(refuse)
    with pytest.raises(IntegrityError, match="refused: busy"):
        vnc.VNCClient(vnc.Endpoint("127.0.0.1", server.port, "pw"))

    def wrong(conn: socket.socket, server: FakeServer) -> None:
        conn.sendall(b"RFB 003.008\n")
        server.recv(conn, 12)
        conn.sendall(b"\x01\x02")
        server.recv(conn, 1)
        conn.sendall(bytes(16))
        server.recv(conn, 16)
        conn.sendall(struct.pack(">I", 1))

    server = FakeServer(wrong)
    with pytest.raises(IntegrityError, match="authentication failed"):
        vnc.VNCClient(vnc.Endpoint("127.0.0.1", server.port, "pw"))
