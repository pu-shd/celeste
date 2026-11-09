"""Check decoded native renderer output without optional image dependencies."""

from __future__ import annotations

import hashlib
import inspect
import json
import struct
from pathlib import Path


def bmp_summary(data: bytes) -> dict[str, int]:
    if len(data) < 54 or data[:2] != b"BM":
        raise ValueError("missing or invalid decoded bitmap")
    size, offset = struct.unpack_from("<I", data, 2)[0], struct.unpack_from("<I", data, 10)[0]
    dib, width, height, planes, bits, compression = struct.unpack_from("<IiiHHI", data, 14)
    if (
        size != len(data)
        or dib < 40
        or offset < 14 + dib
        or width != 128
        or abs(height) != 128
        or planes != 1
        or bits not in (24, 32)
        or compression not in (0, 3)
    ):
        raise ValueError("unexpected bitmap dimensions, format or length")
    stride = ((width * bits + 31) // 32) * 4
    if offset + stride * abs(height) > len(data):
        raise ValueError("incomplete bitmap pixels")
    pixels = set()
    for y in range(abs(height)):
        for x in range(width):
            start = offset + y * stride + x * (bits // 8)
            pixels.add(data[start : start + 3])
    if len(pixels) <= 16:
        raise ValueError("planet rendering is blank or lacks texture detail")
    return {"width": width, "height": abs(height), "colours": len(pixels)}


def guest_script() -> str:
    """Generate trusted VM code from the very function covered by local vectors."""
    return (
        "import struct,sys,json,hashlib\nfrom pathlib import Path\n"
        + inspect.getsource(bmp_summary)
        + "\nimage=Path(sys.argv[2]); raw=image.read_bytes()\n"
        + "assert raw.startswith(b'\\x89PNG\\r\\n\\x1a\\n') or raw.startswith(b'\\xff\\xd8')\n"
        + "report=bmp_summary(Path(sys.argv[1]).read_bytes())\n"
        + "report.update(image=image.name,sha256=hashlib.sha256(raw).hexdigest())\n"
        + "print('NATIVE_RENDER '+json.dumps(report,sort_keys=True))\n"
    )


def validate_evidence(directory: Path) -> Path:
    """Recheck the exported report and preview bytes after the VM transfer."""
    report_path = directory / "report.json"
    if report_path.is_symlink():
        raise ValueError("render report must be a regular file")
    report = json.loads(report_path.read_text())
    rows = report.get("renders")
    if report.get("result") != "pass" or not isinstance(rows, list) or len(rows) != 3:
        raise ValueError("missing or incomplete native render report")
    expected = {"earth.png", "earth.jpg", "moon.png"}
    seen = set()
    for row in rows:
        if not isinstance(row, dict) or not isinstance(row.get("image"), str):
            raise ValueError("unparsed native render record")
        name = row["image"]
        if name not in expected or name in seen:
            raise ValueError("unknown or duplicate native render")
        seen.add(name)
        image = directory / name
        bitmap = directory / (name.replace(".", "-") + ".bmp")
        if any(
            p.is_symlink() or not p.is_file() or p.stat().st_size > 5_000_000
            for p in (image, bitmap)
        ):
            raise ValueError("missing or unsafe native render preview")
        raw = image.read_bytes()
        magic = b"\x89PNG\r\n\x1a\n" if name.endswith(".png") else b"\xff\xd8"
        if not raw.startswith(magic) or hashlib.sha256(raw).hexdigest() != row.get("sha256"):
            raise ValueError("native render preview bytes changed")
        actual = bmp_summary(bitmap.read_bytes())
        if any(row.get(key) != value for key, value in actual.items()):
            raise ValueError("decoded native render differs from its report")
    return report_path
