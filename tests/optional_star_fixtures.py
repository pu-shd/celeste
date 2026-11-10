from __future__ import annotations

import io
import tarfile

from cartes.optional_star_native import DRIVER_RELATIVE
from tests.profile_fixtures import DRIVER_BYTES


def add_driver(archive: tarfile.TarFile) -> None:
    member = tarfile.TarInfo(DRIVER_RELATIVE)
    member.mode = 0o555
    member.size = len(DRIVER_BYTES)
    archive.addfile(member, io.BytesIO(DRIVER_BYTES))
