"""Small numpy image helpers for native-test evidence: PNG and FITS headers, star
counts, and finding a rendered picture on a screenshot."""

from __future__ import annotations

import struct
import zlib

import numpy as np
from numpy.typing import NDArray

from cartes.errors import IntegrityError

Image = NDArray[np.uint8]

PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
MAX_PIXELS = 40_000_000


def _chunks(data: bytes) -> list[tuple[bytes, bytes]]:
    if not data.startswith(PNG_SIGNATURE):
        raise IntegrityError("not a PNG image")
    out, pos = [], len(PNG_SIGNATURE)
    while pos + 12 <= len(data):
        (size,) = struct.unpack(">I", data[pos : pos + 4])
        kind = data[pos + 4 : pos + 8]
        body = data[pos + 8 : pos + 8 + size]
        if len(body) != size:
            raise IntegrityError("truncated PNG chunk")
        out.append((kind, body))
        pos += 12 + size
        if kind == b"IEND":
            return out
    raise IntegrityError("PNG has no IEND chunk")


def decode_png(data: bytes) -> Image:
    """Decode an 8-bit, non-interlaced grey, RGB, grey+alpha, RGBA or palette PNG to
    an RGB array; alpha is composited over black."""
    chunks = _chunks(data)
    if chunks[0][0] != b"IHDR":
        raise IntegrityError("PNG does not start with IHDR")
    width, height, depth, colour, _, _, interlace = struct.unpack(">IIBBBBB", chunks[0][1])
    if depth != 8 or interlace != 0 or colour not in (0, 2, 3, 4, 6):
        raise IntegrityError(f"unsupported PNG format: depth {depth}, colour type {colour}")
    if width == 0 or height == 0 or width * height > MAX_PIXELS:
        raise IntegrityError("PNG dimensions out of range")
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[colour]
    palette = next((b for k, b in chunks if k == b"PLTE"), None)
    raw = zlib.decompress(b"".join(b for k, b in chunks if k == b"IDAT"))
    stride = width * channels
    if len(raw) != height * (stride + 1):
        raise IntegrityError("PNG image data has the wrong size")
    rows = np.frombuffer(raw, dtype=np.uint8).reshape(height, stride + 1)
    out = np.zeros((height, stride), dtype=np.uint8)
    previous = np.zeros(stride, dtype=np.int32)
    for y in range(height):
        kind = int(rows[y, 0])
        line = rows[y, 1:].astype(np.int32)
        if kind == 0:
            cur = line
        elif kind == 2:
            cur = (line + previous) & 0xFF
        elif kind in (1, 3, 4):
            cur = np.zeros(stride, dtype=np.int32)
            for x in range(stride):
                left = int(cur[x - channels]) if x >= channels else 0
                up = int(previous[x])
                if kind == 1:
                    predictor = left
                elif kind == 3:
                    predictor = (left + up) >> 1
                else:
                    upleft = int(previous[x - channels]) if x >= channels else 0
                    p = left + up - upleft
                    pa, pb, pc = abs(p - left), abs(p - up), abs(p - upleft)
                    predictor = left if pa <= pb and pa <= pc else up if pb <= pc else upleft
                cur[x] = (int(line[x]) + predictor) & 0xFF
        else:
            raise IntegrityError(f"invalid PNG filter type {kind}")
        out[y] = cur
        previous = cur
    pixels = out.reshape(height, width, channels)
    if colour == 3:
        if palette is None or len(palette) % 3:
            raise IntegrityError("palette PNG without a valid palette")
        table = np.frombuffer(palette, dtype=np.uint8).reshape(-1, 3)
        index = pixels[:, :, 0]
        if int(index.max()) >= len(table):
            raise IntegrityError("PNG palette index out of range")
        return np.ascontiguousarray(table[index])
    if colour in (0, 4):
        grey = pixels[:, :, :1]
        rgb = np.repeat(grey, 3, axis=2)
        alpha = pixels[:, :, 1:2] if colour == 4 else None
    else:
        rgb = pixels[:, :, :3]
        alpha = pixels[:, :, 3:4] if colour == 6 else None
    if alpha is not None:
        rgb = (rgb.astype(np.uint16) * alpha // 255).astype(np.uint8)
    return np.ascontiguousarray(rgb)


def encode_png(image: Image, level: int = 6) -> bytes:
    if image.ndim != 3 or image.shape[2] != 3 or image.dtype != np.uint8:
        raise ValueError("encode_png needs an RGB uint8 array")
    height, width, _ = image.shape
    raw = np.zeros((height, width * 3 + 1), dtype=np.uint8)
    raw[:, 1:] = image.reshape(height, width * 3)

    def chunk(kind: bytes, body: bytes) -> bytes:
        crc = zlib.crc32(kind + body) & 0xFFFFFFFF
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", crc)

    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return (
        PNG_SIGNATURE
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(raw.tobytes(), level))
        + chunk(b"IEND", b"")
    )


def downscale(image: Image, factor: int) -> Image:
    """Average factor x factor blocks (Retina framebuffer pixels to points)."""
    if factor == 1:
        return image
    h, w = image.shape[0] // factor * factor, image.shape[1] // factor * factor
    blocks = image[:h, :w].reshape(h // factor, factor, w // factor, factor, -1)
    out: Image = blocks.mean(axis=(1, 3)).astype(np.uint8)
    return out


def grey(image: Image) -> NDArray[np.float64]:
    out: NDArray[np.float64] = image.astype(np.float64) @ np.array([0.299, 0.587, 0.114])
    return out


def find_picture(screen: Image, picture: Image) -> tuple[float, int, int]:
    """Best normalized cross-correlation of `picture` on `screen` (same scale).

    Returns (score, x, y) of the top-left corner; a score near 1 means the exact
    picture is on screen. Computed on 1/4-scale grey images with FFTs, then refined at
    full scale around the best coarse match.
    """
    ph, pw = picture.shape[:2]
    sh, sw = screen.shape[:2]
    if ph > sh or pw > sw or ph < 16 or pw < 16:
        return 0.0, 0, 0
    coarse = 4
    s = grey(downscale(screen, coarse))
    p = grey(downscale(picture, coarse))
    score, cx, cy = _ncc_best(s, p)
    best = (score, cx * coarse, cy * coarse)
    full_s, full_p = grey(screen), grey(picture)
    for y in range(max(0, cy * coarse - coarse), min(sh - ph, cy * coarse + coarse) + 1):
        for x in range(max(0, cx * coarse - coarse), min(sw - pw, cx * coarse + coarse) + 1):
            window = full_s[y : y + ph, x : x + pw]
            value = _ncc(window, full_p)
            if value > best[0]:
                best = (value, x, y)
    return best


def subject_crop(picture: Image, *, level: float = 24.0, margin: int = 2) -> Image:
    """Crop a rendered picture to the bounding box of its non-background pixels.

    Xplanet draws a planet on black; the application may overlay captions on the black
    margins, so only the planet itself is compared with the screen."""
    g = grey(picture)
    ys, xs = np.nonzero(g > level)
    if len(ys) == 0:
        return picture[:0, :0]
    y0, y1 = max(0, int(ys.min()) - margin), min(g.shape[0], int(ys.max()) + margin + 1)
    x0, x1 = max(0, int(xs.min()) - margin), min(g.shape[1], int(xs.max()) + margin + 1)
    return picture[y0:y1, x0:x1]


def _ncc(a: NDArray[np.float64], b: NDArray[np.float64]) -> float:
    a, b = a - a.mean(), b - b.mean()
    denominator = float(np.sqrt((a * a).sum() * (b * b).sum()))
    return float((a * b).sum() / denominator) if denominator > 0 else 0.0


def _ncc_best(s: NDArray[np.float64], p: NDArray[np.float64]) -> tuple[float, int, int]:
    sh, sw = s.shape
    ph, pw = p.shape
    if ph > sh or pw > sw:
        return 0.0, 0, 0
    p0 = p - p.mean()
    pnorm = float(np.sqrt((p0 * p0).sum()))
    if pnorm == 0:
        return 0.0, 0, 0
    size = (sh + ph, sw + pw)
    corr = np.fft.irfft2(np.fft.rfft2(s, size) * np.conj(np.fft.rfft2(p0, size)), size)
    corr = corr[: sh - ph + 1, : sw - pw + 1]
    integral = np.pad(s, ((1, 0), (1, 0))).cumsum(0).cumsum(1)
    integral2 = np.pad(s * s, ((1, 0), (1, 0))).cumsum(0).cumsum(1)

    def box(t: NDArray[np.float64]) -> NDArray[np.float64]:
        return t[ph:, pw:] - t[:-ph, pw:] - t[ph:, :-pw] + t[:-ph, :-pw]

    n = ph * pw
    sums, sums2 = box(integral), box(integral2)
    variance = np.maximum(sums2 - sums * sums / n, 0)
    with np.errstate(divide="ignore", invalid="ignore"):
        scores = np.where(variance > 1e-6, corr / (np.sqrt(variance) * pnorm), 0.0)
    y, x = np.unravel_index(int(np.argmax(scores)), scores.shape)
    return float(scores[y, x]), int(x), int(y)


def point_sources(image: Image, *, threshold: float = 60.0) -> int:
    """Count compact bright features (stars) on a chart image.

    A star is a 7x7 local maximum of the grey level that stands `threshold` above the
    median of its 32x32 tile and fades back to that level within 9 px along both its
    row and its column, which rejects grid lines and the strokes of labels.
    """
    g = grey(image)
    h, w = g.shape
    if h < 16 or w < 16:
        return 0
    tile = 32
    th, tw = -(-h // tile), -(-w // tile)
    padded = np.pad(g, ((0, th * tile - h), (0, tw * tile - w)), mode="edge")
    medians = np.median(padded.reshape(th, tile, tw, tile).swapaxes(1, 2).reshape(th, tw, -1), 2)
    background = np.repeat(np.repeat(medians, tile, 0), tile, 1)[:h, :w]
    windows = np.lib.stride_tricks.sliding_window_view(np.pad(g, 3, mode="edge"), (7, 7))
    peaks = (g >= windows.max(axis=(2, 3))) & (g - background >= threshold)
    count = 0
    taken = np.zeros_like(peaks)
    for y, x in zip(*np.nonzero(peaks), strict=True):
        if taken[max(0, y - 3) : y + 4, max(0, x - 3) : x + 4].any():
            continue
        limit = background[y, x] + threshold / 2
        row = g[y, max(0, x - 9) : x + 10]
        col = g[max(0, y - 9) : y + 10, x]
        if (row > limit).sum() <= 9 and (col > limit).sum() <= 9:
            count += 1
            taken[y, x] = True
    return count


def fits_header(data: bytes) -> dict[str, str]:
    """Parse the primary FITS header cards (80-byte records up to END)."""
    if not data.startswith(b"SIMPLE  ="):
        raise IntegrityError("not a FITS file")
    cards: dict[str, str] = {}
    for pos in range(0, min(len(data), 2880 * 36), 80):
        card = data[pos : pos + 80].decode("ascii", errors="replace")
        key = card[:8].strip()
        if key == "END":
            return cards
        if card[8:10] == "= ":
            value = card[10:].split("/", 1)[0].strip().strip("'").strip()
            cards[key] = value
    raise IntegrityError("FITS header has no END card")
