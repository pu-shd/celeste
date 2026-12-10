"""Image evidence helpers used by the automated native GUI checks."""

from __future__ import annotations

import struct
import zlib

import numpy as np
import pytest

from cartes import imaging
from cartes.errors import IntegrityError


def _png(rows: list[bytes], width: int, height: int, colour: int, extra: bytes = b"") -> bytes:
    def chunk(kind: bytes, body: bytes) -> bytes:
        return (
            struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
        )

    header = struct.pack(">IIBBBBB", width, height, 8, colour, 0, 0, 0)
    return (
        imaging.PNG_SIGNATURE
        + chunk(b"IHDR", header)
        + extra
        + chunk(b"IDAT", zlib.compress(b"".join(rows)))
        + chunk(b"IEND", b"")
    )


def _random_image(seed: int, height: int = 37, width: int = 53) -> imaging.Image:
    return np.random.default_rng(seed).integers(0, 256, (height, width, 3), dtype=np.uint8)


def test_png_round_trip() -> None:
    image = _random_image(1)
    assert (imaging.decode_png(imaging.encode_png(image)) == image).all()


@pytest.mark.parametrize("kind", [0, 1, 2, 3, 4])
def test_png_filters(kind: int) -> None:
    """Each PNG filter type reconstructs the same pixels (xplanet and LCL use several)."""
    image = _random_image(kind, 9, 11).astype(np.int32)
    flat = image.reshape(9, 33)
    rows = []
    previous = np.zeros(33, dtype=np.int32)
    for y in range(9):
        line = flat[y]
        left = np.concatenate([[0, 0, 0], line[:-3]])
        upleft = np.concatenate([[0, 0, 0], previous[:-3]])
        if kind == 0:
            encoded = line
        elif kind == 1:
            encoded = line - left
        elif kind == 2:
            encoded = line - previous
        elif kind == 3:
            encoded = line - (left + previous) // 2
        else:
            p = left + previous - upleft
            pa, pb, pc = abs(p - left), abs(p - previous), abs(p - upleft)
            predictor = np.where(
                (pa <= pb) & (pa <= pc), left, np.where(pb <= pc, previous, upleft)
            )
            encoded = line - predictor
        rows.append(bytes([kind]) + bytes((encoded & 0xFF).astype(np.uint8)))
        previous = line
    decoded = imaging.decode_png(_png(rows, 11, 9, 2))
    assert (decoded == image.astype(np.uint8)).all()


def test_png_alpha_grey_and_palette() -> None:
    rgba = _png([b"\x00" + bytes([200, 100, 50, 128])], 1, 1, 6)
    assert imaging.decode_png(rgba).tolist() == [[[100, 50, 25]]]
    grey_alpha = _png([b"\x00" + bytes([255, 255])], 1, 1, 4)
    assert imaging.decode_png(grey_alpha).tolist() == [[[255, 255, 255]]]
    palette = struct.pack(">I", 6) + b"PLTE" + bytes([1, 2, 3, 4, 5, 6])
    palette += struct.pack(">I", zlib.crc32(b"PLTE" + bytes([1, 2, 3, 4, 5, 6])))
    indexed = _png([b"\x00\x01\x00"], 2, 1, 3, palette)
    assert imaging.decode_png(indexed).tolist() == [[[4, 5, 6], [1, 2, 3]]]


def test_png_rejects_malformed_input() -> None:
    with pytest.raises(IntegrityError):
        imaging.decode_png(b"GIF89a")
    with pytest.raises(IntegrityError, match="wrong size"):
        imaging.decode_png(_png([b"\x00\x01"], 2, 1, 2))
    with pytest.raises(IntegrityError, match="filter"):
        imaging.decode_png(_png([b"\x07" + bytes(6)], 2, 1, 2))


def test_find_picture_locates_an_exact_copy() -> None:
    screen = np.full((300, 400, 3), 200, dtype=np.uint8)
    picture = _random_image(7, 60, 80)
    screen[123:183, 211:291] = picture
    score, x, y = imaging.find_picture(screen, picture)
    assert score > 0.99 and (x, y) == (211, 123)
    absent = _random_image(8, 60, 80)
    assert imaging.find_picture(screen, absent)[0] < 0.5


def test_find_picture_is_not_fooled_by_a_placeholder() -> None:
    """Issue #47: the Details pane drew a "?" box instead of the thumbnail."""
    yy, xx = np.mgrid[0:100, 0:100]
    disk = ((yy - 50) ** 2 + (xx - 50) ** 2 < 40**2)[:, :, None] * np.array([200, 150, 90])
    planet = (disk + (xx[:, :, None] % 7) * 3).astype(np.uint8)
    screen = np.full((240, 320, 3), 255, dtype=np.uint8)
    screen[20:36, 20:36] = [60, 120, 220]  # the placeholder icon
    assert imaging.find_picture(screen, imaging.subject_crop(planet))[0] < 0.5
    screen[100:200, 150:250] = planet
    assert imaging.find_picture(screen, imaging.subject_crop(planet))[0] > 0.95


def test_subject_crop_ignores_black_margins() -> None:
    picture = np.zeros((50, 60, 3), dtype=np.uint8)
    picture[20:30, 10:25] = 180
    assert imaging.subject_crop(picture, margin=0).shape == (10, 15, 3)
    assert imaging.subject_crop(np.zeros((5, 5, 3), dtype=np.uint8)).size == 0


def test_point_sources_counts_stars_not_lines_or_text() -> None:
    image = np.full((200, 300, 3), 10, dtype=np.uint8)
    image[100, :] = 200  # a grid line
    image[:, 150] = 200
    image[40:52, 30:90] = 220  # a label block
    assert imaging.point_sources(image) == 0
    stars = [(y, x) for y in (20, 70, 130, 180) for x in (20, 110, 200, 270)]
    for y, x in stars:
        image[y - 1 : y + 2, x - 1 : x + 2] = 120
        image[y, x] = 255
    assert imaging.point_sources(image) == len(stars)


def test_downscale_averages_blocks() -> None:
    image = np.zeros((4, 4, 3), dtype=np.uint8)
    image[0, 0] = 200
    image[1, 1] = 200
    assert imaging.downscale(image, 2)[0, 0].tolist() == [100, 100, 100]


def test_fits_header() -> None:
    cards = [
        "SIMPLE  =                    T / Written by SkyView",
        "NAXIS   =                    2",
        "CRVAL1  =       83.82208333333 / RA",
        "CTYPE1  = 'RA---TAN'",
        "END",
    ]
    data = b"".join(c.ljust(80).encode() for c in cards).ljust(2880, b" ")
    header = imaging.fits_header(data)
    assert header["NAXIS"] == "2" and header["CTYPE1"] == "RA---TAN"
    assert float(header["CRVAL1"]) == pytest.approx(83.8220833)
    with pytest.raises(IntegrityError):
        imaging.fits_header(b"<HTML>timeout</HTML>")
    with pytest.raises(IntegrityError, match="END"):
        imaging.fits_header(data.replace(b"END ", b"XND "))
