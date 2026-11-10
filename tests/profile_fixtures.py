from __future__ import annotations

import io
import tarfile
from pathlib import Path

DRIVER_BYTES = b"\xcf\xfa\xed\xfe\x0c\x00\x00\x01" + bytes(32)


def write_driver(path: Path) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(DRIVER_BYTES)
    path.chmod(0o555)
    return path


def add_driver(archive: tarfile.TarFile) -> None:
    info = tarfile.TarInfo("native-tests/profile-import/profile-driver")
    info.mode = 0o555
    info.size = len(DRIVER_BYTES)
    archive.addfile(info, io.BytesIO(DRIVER_BYTES))
