"""Minimal RFB (VNC) client for driving a test VM's display.

Tart's ``--vnc-experimental`` exposes Virtualization.framework's own VNC server on the
host's loopback. It shows the VM's virtual display and injects events through the VM's
virtual keyboard and pointer, so the guest needs no Screen Recording or Accessibility
permission and the clean image stays unmodified. Only what the native tests need is
implemented: VNC authentication, raw framebuffer updates, key and pointer events.
"""

from __future__ import annotations

import re
import socket
import struct
import time
from collections.abc import Sequence
from dataclasses import dataclass

import numpy as np
from numpy.typing import NDArray

from cartes.errors import IntegrityError

# --------------------------------------------------------------------------- DES (VNC auth)
# RFB's "VNC authentication" encrypts the server's 16-byte challenge with single DES,
# using the password (padded to 8 bytes) with the bits of each byte mirrored as the key.
# DES is implemented here because only this legacy handshake needs it.

_PC1 = (
    57, 49, 41, 33, 25, 17, 9, 1, 58, 50, 42, 34, 26, 18, 10, 2, 59, 51, 43, 35, 27, 19, 11,
    3, 60, 52, 44, 36, 63, 55, 47, 39, 31, 23, 15, 7, 62, 54, 46, 38, 30, 22, 14, 6, 61, 53,
    45, 37, 29, 21, 13, 5, 28, 20, 12, 4,
)  # fmt: skip
_PC2 = (
    14, 17, 11, 24, 1, 5, 3, 28, 15, 6, 21, 10, 23, 19, 12, 4, 26, 8, 16, 7, 27, 20, 13, 2,
    41, 52, 31, 37, 47, 55, 30, 40, 51, 45, 33, 48, 44, 49, 39, 56, 34, 53, 46, 42, 50, 36,
    29, 32,
)  # fmt: skip
_SHIFTS = (1, 1, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 1)
_IP = (
    58, 50, 42, 34, 26, 18, 10, 2, 60, 52, 44, 36, 28, 20, 12, 4, 62, 54, 46, 38, 30, 22, 14,
    6, 64, 56, 48, 40, 32, 24, 16, 8, 57, 49, 41, 33, 25, 17, 9, 1, 59, 51, 43, 35, 27, 19,
    11, 3, 61, 53, 45, 37, 29, 21, 13, 5, 63, 55, 47, 39, 31, 23, 15, 7,
)  # fmt: skip
_FP = (
    40, 8, 48, 16, 56, 24, 64, 32, 39, 7, 47, 15, 55, 23, 63, 31, 38, 6, 46, 14, 54, 22, 62,
    30, 37, 5, 45, 13, 53, 21, 61, 29, 36, 4, 44, 12, 52, 20, 60, 28, 35, 3, 43, 11, 51, 19,
    59, 27, 34, 2, 42, 10, 50, 18, 58, 26, 33, 1, 41, 9, 49, 17, 57, 25,
)  # fmt: skip
_E = (
    32, 1, 2, 3, 4, 5, 4, 5, 6, 7, 8, 9, 8, 9, 10, 11, 12, 13, 12, 13, 14, 15, 16, 17, 16, 17,
    18, 19, 20, 21, 20, 21, 22, 23, 24, 25, 24, 25, 26, 27, 28, 29, 28, 29, 30, 31, 32, 1,
)  # fmt: skip
_P = (
    16, 7, 20, 21, 29, 12, 28, 17, 1, 15, 23, 26, 5, 18, 31, 10, 2, 8, 24, 14, 32, 27, 3, 9,
    19, 13, 30, 6, 22, 11, 4, 25,
)  # fmt: skip
_S = (
    (14, 4, 13, 1, 2, 15, 11, 8, 3, 10, 6, 12, 5, 9, 0, 7, 0, 15, 7, 4, 14, 2, 13, 1, 10, 6,
     12, 11, 9, 5, 3, 8, 4, 1, 14, 8, 13, 6, 2, 11, 15, 12, 9, 7, 3, 10, 5, 0, 15, 12, 8, 2,
     4, 9, 1, 7, 5, 11, 3, 14, 10, 0, 6, 13),
    (15, 1, 8, 14, 6, 11, 3, 4, 9, 7, 2, 13, 12, 0, 5, 10, 3, 13, 4, 7, 15, 2, 8, 14, 12, 0,
     1, 10, 6, 9, 11, 5, 0, 14, 7, 11, 10, 4, 13, 1, 5, 8, 12, 6, 9, 3, 2, 15, 13, 8, 10, 1,
     3, 15, 4, 2, 11, 6, 7, 12, 0, 5, 14, 9),
    (10, 0, 9, 14, 6, 3, 15, 5, 1, 13, 12, 7, 11, 4, 2, 8, 13, 7, 0, 9, 3, 4, 6, 10, 2, 8, 5,
     14, 12, 11, 15, 1, 13, 6, 4, 9, 8, 15, 3, 0, 11, 1, 2, 12, 5, 10, 14, 7, 1, 10, 13, 0, 6,
     9, 8, 7, 4, 15, 14, 3, 11, 5, 2, 12),
    (7, 13, 14, 3, 0, 6, 9, 10, 1, 2, 8, 5, 11, 12, 4, 15, 13, 8, 11, 5, 6, 15, 0, 3, 4, 7, 2,
     12, 1, 10, 14, 9, 10, 6, 9, 0, 12, 11, 7, 13, 15, 1, 3, 14, 5, 2, 8, 4, 3, 15, 0, 6, 10,
     1, 13, 8, 9, 4, 5, 11, 12, 7, 2, 14),
    (2, 12, 4, 1, 7, 10, 11, 6, 8, 5, 3, 15, 13, 0, 14, 9, 14, 11, 2, 12, 4, 7, 13, 1, 5, 0,
     15, 10, 3, 9, 8, 6, 4, 2, 1, 11, 10, 13, 7, 8, 15, 9, 12, 5, 6, 3, 0, 14, 11, 8, 12, 7,
     1, 14, 2, 13, 6, 15, 0, 9, 10, 4, 5, 3),
    (12, 1, 10, 15, 9, 2, 6, 8, 0, 13, 3, 4, 14, 7, 5, 11, 10, 15, 4, 2, 7, 12, 9, 5, 6, 1,
     13, 14, 0, 11, 3, 8, 9, 14, 15, 5, 2, 8, 12, 3, 7, 0, 4, 10, 1, 13, 11, 6, 4, 3, 2, 12,
     9, 5, 15, 10, 11, 14, 1, 7, 6, 0, 8, 13),
    (4, 11, 2, 14, 15, 0, 8, 13, 3, 12, 9, 7, 5, 10, 6, 1, 13, 0, 11, 7, 4, 9, 1, 10, 14, 3,
     5, 12, 2, 15, 8, 6, 1, 4, 11, 13, 12, 3, 7, 14, 10, 15, 6, 8, 0, 5, 9, 2, 6, 11, 13, 8,
     1, 4, 10, 7, 9, 5, 0, 15, 14, 2, 3, 12),
    (13, 2, 8, 4, 6, 15, 11, 1, 10, 9, 3, 14, 5, 0, 12, 7, 1, 15, 13, 8, 10, 3, 7, 4, 12, 5,
     6, 11, 0, 14, 9, 2, 7, 11, 4, 1, 9, 12, 14, 2, 0, 6, 10, 13, 15, 3, 5, 8, 2, 1, 14, 7, 4,
     10, 8, 13, 15, 12, 9, 0, 3, 5, 6, 11),
)  # fmt: skip


def _permute(value: int, table: Sequence[int], width: int) -> int:
    out = 0
    for position in table:
        out = (out << 1) | ((value >> (width - position)) & 1)
    return out


def des_encrypt_block(key: bytes, block: bytes) -> bytes:
    """Encrypt one 8-byte block with single DES (FIPS 46-3)."""
    if len(key) != 8 or len(block) != 8:
        raise ValueError("DES key and block must be 8 bytes")
    cd = _permute(int.from_bytes(key, "big"), _PC1, 64)
    c, d = cd >> 28, cd & 0xFFFFFFF
    subkeys = []
    for shift in _SHIFTS:
        c = ((c << shift) | (c >> (28 - shift))) & 0xFFFFFFF
        d = ((d << shift) | (d >> (28 - shift))) & 0xFFFFFFF
        subkeys.append(_permute((c << 28) | d, _PC2, 56))
    bits = _permute(int.from_bytes(block, "big"), _IP, 64)
    left, right = bits >> 32, bits & 0xFFFFFFFF
    for subkey in subkeys:
        x = _permute(right, _E, 32) ^ subkey
        s_out = 0
        for i in range(8):
            chunk = (x >> (42 - 6 * i)) & 0x3F
            row = ((chunk & 0x20) >> 4) | (chunk & 1)
            s_out = (s_out << 4) | _S[i][row * 16 + ((chunk >> 1) & 0xF)]
        left, right = right, left ^ _permute(s_out, _P, 32)
    return _permute((right << 32) | left, _FP, 64).to_bytes(8, "big")


def vnc_auth_response(password: str, challenge: bytes) -> bytes:
    if len(challenge) != 16:
        raise IntegrityError("VNC challenge must be 16 bytes")
    raw = password.encode()[:8].ljust(8, b"\0")
    key = bytes(int(f"{b:08b}"[::-1], 2) for b in raw)
    return des_encrypt_block(key, challenge[:8]) + des_encrypt_block(key, challenge[8:])


# --------------------------------------------------------------------------- keys

KEYSYMS = {
    "return": 0xFF0D,
    "escape": 0xFF1B,
    "tab": 0xFF09,
    "backspace": 0xFF08,
    "delete": 0xFFFF,
    "left": 0xFF51,
    "up": 0xFF52,
    "right": 0xFF53,
    "down": 0xFF54,
    "pageup": 0xFF55,
    "pagedown": 0xFF56,
    "home": 0xFF50,
    "end": 0xFF57,
    "shift": 0xFFE1,
    "ctrl": 0xFFE3,
    # Virtualization.framework's VNC server maps X11 Alt_L to Command and Meta_L to Option
    # (probed on macOS 27 guests: Alt_L+A selects all, Meta_L+A types "å").
    "cmd": 0xFFE9,
    "option": 0xFFE7,
    "space": 0x20,
}
for _n in range(1, 13):
    KEYSYMS[f"f{_n}"] = 0xFFBE + _n - 1


def keysym(name: str) -> int:
    if name in KEYSYMS:
        return KEYSYMS[name]
    if len(name) == 1 and 0x20 <= ord(name) <= 0x7E:
        return ord(name)
    raise ValueError(f"unknown key {name!r}")


Frame = NDArray[np.uint8]


@dataclass(frozen=True)
class Endpoint:
    host: str
    port: int
    password: str


def parse_url(url: str) -> Endpoint:
    """Parse tart's ``vnc://:password@127.0.0.1:port`` announcement."""
    match = re.fullmatch(r"vnc://:([^@\s]*)@(127\.0\.0\.1|localhost):([0-9]{1,5})/?", url)
    if match is None:
        raise IntegrityError("VNC endpoint must be a loopback vnc:// URL")
    return Endpoint(match.group(2), int(match.group(3)), match.group(1))


class VNCClient:
    """A connected RFB 3.8 session with a 32-bit little-endian BGRX pixel format."""

    def __init__(self, endpoint: Endpoint, *, timeout: float = 30.0) -> None:
        self.sock = socket.create_connection((endpoint.host, endpoint.port), timeout=timeout)
        self.buttons = 0
        self._handshake(endpoint.password)

    # -- protocol helpers
    def _recv(self, size: int) -> bytes:
        data = bytearray()
        while len(data) < size:
            chunk = self.sock.recv(size - len(data))
            if not chunk:
                raise IntegrityError("VNC server closed the connection")
            data += chunk
        return bytes(data)

    def _handshake(self, password: str) -> None:
        version = self._recv(12)
        if not version.startswith(b"RFB 003."):
            raise IntegrityError(f"not an RFB server: {version!r}")
        self.sock.sendall(b"RFB 003.008\n")
        count = self._recv(1)[0]
        if count == 0:
            reason = self._recv(struct.unpack(">I", self._recv(4))[0])
            raise IntegrityError("VNC server refused: " + reason.decode(errors="replace"))
        types = self._recv(count)
        if 2 in types:
            self.sock.sendall(b"\x02")
            self.sock.sendall(vnc_auth_response(password, self._recv(16)))
        elif 1 in types:
            self.sock.sendall(b"\x01")
        else:
            raise IntegrityError(f"no supported VNC security type in {list(types)}")
        if struct.unpack(">I", self._recv(4))[0] != 0:
            raise IntegrityError("VNC authentication failed")
        self.sock.sendall(b"\x01")  # shared session
        width, height = struct.unpack(">HH", self._recv(4))
        self._recv(16)  # server pixel format; replaced below
        self._recv(struct.unpack(">I", self._recv(4))[0])  # desktop name
        self.width, self.height = width, height
        # 32 bpp, depth 24, little-endian, true colour, max 255, shifts R16 G8 B0.
        fmt = struct.pack(">BBBBHHHBBB3x", 32, 24, 0, 1, 255, 255, 255, 16, 8, 0)
        self.sock.sendall(b"\x00\x00\x00\x00" + fmt)
        # Raw pixels plus the DesktopSize and ExtendedDesktopSize pseudo-encodings: the
        # Virtualization.framework server aborts the whole VM if a client lacks them.
        self.sock.sendall(struct.pack(">BxHiii", 2, 3, 0, -223, -308))
        self.frame: Frame = np.zeros((height, width, 3), dtype=np.uint8)

    def close(self) -> None:
        self.sock.close()

    def __enter__(self) -> VNCClient:
        return self

    def __exit__(self, *exc: object) -> None:
        self.close()

    # -- framebuffer
    def capture(self, *, timeout: float = 30.0) -> Frame:
        """Request a full, non-incremental update and return it as an RGB array."""
        self.sock.sendall(struct.pack(">BBHHHH", 3, 0, 0, 0, self.width, self.height))
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            kind = self._recv(1)[0]
            if kind == 0:
                self._read_update()
                return self.frame.copy()
            if kind == 1:  # colour map entries
                _, _, n = struct.unpack(">xHH", self._recv(5))
                self._recv(6 * n)
            elif kind == 2:  # bell
                continue
            elif kind == 3:  # server cut text
                self._recv(struct.unpack(">3xI", self._recv(7))[0])
            else:
                raise IntegrityError(f"unexpected VNC message type {kind}")
        raise IntegrityError("no VNC framebuffer update in time")

    def _read_update(self) -> None:
        (count,) = struct.unpack(">xH", self._recv(3))
        for _ in range(count):
            x, y, w, h, encoding = struct.unpack(">HHHHi", self._recv(12))
            if encoding in (-223, -308):  # DesktopSize, ExtendedDesktopSize
                if encoding == -308:
                    screens = self._recv(4)[0]
                    self._recv(16 * screens)
                self.width, self.height = w, h
                self.frame = np.zeros((h, w, 3), dtype=np.uint8)
                continue
            if encoding != 0:
                raise IntegrityError(f"unsupported VNC encoding {encoding}")
            raw = np.frombuffer(self._recv(w * h * 4), dtype=np.uint8).reshape(h, w, 4)
            self.frame[y : y + h, x : x + w] = raw[:, :, 2::-1]

    # -- input
    def key(self, name: str, down: bool) -> None:
        self.sock.sendall(struct.pack(">BBxxI", 4, 1 if down else 0, keysym(name)))

    def press(self, *names: str, hold: float = 0.05) -> None:
        """Press a chord such as ("cmd", "shift", "/") and release in reverse order."""
        for name in names:
            self.key(name, True)
            time.sleep(0.02)
        time.sleep(hold)
        for name in reversed(names):
            self.key(name, False)
            time.sleep(0.02)
        time.sleep(0.1)

    def type_text(self, text: str) -> None:
        for char in text:
            if char.isupper() or char in '~!@#$%^&*()_+{}|:"<>?':
                self.press("shift", char)
            else:
                self.press(char)

    def pointer(self, x: int, y: int, buttons: int | None = None) -> None:
        if buttons is not None:
            self.buttons = buttons
        self.sock.sendall(struct.pack(">BBHH", 5, self.buttons, x, y))

    def click(self, x: int, y: int, *, button: int = 1, count: int = 1) -> None:
        self.pointer(x, y, 0)
        time.sleep(0.15)
        for _ in range(count):
            self.pointer(x, y, button)
            time.sleep(0.05)
            self.pointer(x, y, 0)
            time.sleep(0.08)
        time.sleep(0.2)

    def scroll(self, x: int, y: int, clicks: int) -> None:
        mask = 8 if clicks < 0 else 16  # buttons 4 and 5 are wheel up and down
        for _ in range(abs(clicks)):
            self.pointer(x, y, mask)
            self.pointer(x, y, 0)
            time.sleep(0.03)
