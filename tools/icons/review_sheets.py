# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Build review sheets for the SF Symbols icon map.

The contact sheet shows Celeste's own theme icons and may be committed. The
comparison sheet adds rendered SF Symbols, needs macOS, and must stay local.
"""

from __future__ import annotations

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from tools.icons.icon_hints import ICON_COUNT
from tools.icons.icon_map import ROOT, Row, load_rows

THEME_DIR = ROOT / "tools" / "data" / "Themes" / "default" / "daylight" / "32x32"
RENDERER = Path(__file__).with_name("render_symbols.swift")
FIT_COLOURS = {"Exact": "#1a7f37", "Close": "#b26a00", "Custom": "#c62828"}
FONT_PATHS = (
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
)

Font = ImageFont.FreeTypeFont | ImageFont.ImageFont


def font(size: int) -> Font:
    for path in FONT_PATHS:
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default(size)


def icon(index: int, theme_dir: Path, size: int) -> Image.Image:
    with Image.open(theme_dir / f"i{index}.png") as raw:
        rgba = raw.convert("RGBA")
    flat = Image.new("RGBA", rgba.size, "white")
    flat.alpha_composite(rgba)
    return flat.convert("RGB").resize((size, size), Image.Resampling.NEAREST)


def _centre(
    draw: ImageDraw.ImageDraw, box: tuple[int, int, int], text: str, face: Font, fill: str
) -> None:
    left, top, width = box
    length = draw.textlength(text, font=face)
    draw.text((left + (width - length) / 2, top), text, font=face, fill=fill)


def contact_sheet(theme_dir: Path = THEME_DIR, columns: int = 17) -> Image.Image:
    cell_w, cell_h, icon_px = 104, 116, 64
    rows = -(-ICON_COUNT // columns)
    sheet = Image.new("RGB", (columns * cell_w, rows * cell_h), "white")
    draw = ImageDraw.Draw(sheet)
    face = font(20)
    for index in range(ICON_COUNT):
        x, y = (index % columns) * cell_w, (index // columns) * cell_h
        sheet.paste(icon(index, theme_dir, icon_px), (x + (cell_w - icon_px) // 2, y + 10))
        _centre(draw, (x, y + icon_px + 18, cell_w), str(index), face, "#222")
    return sheet


def _wrap(draw: ImageDraw.ImageDraw, text: str, face: Font, width: int) -> list[str]:
    lines: list[str] = []
    for word in text.split(" "):
        trial = f"{lines[-1]} {word}" if lines else word
        if lines and draw.textlength(trial, font=face) <= width:
            lines[-1] = trial
        else:
            lines.append(word)
    return lines


def comparison_sheet(
    rows: list[Row], symbol_dir: Path, theme_dir: Path = THEME_DIR, columns: int = 7
) -> Image.Image:
    cell_w, cell_h, gap, icon_px = 270, 176, 10, 64
    title_h = 50
    count = len(rows)
    grid_rows = -(-count // columns)
    sheet = Image.new(
        "RGB",
        (columns * (cell_w + gap) + gap, title_h + grid_rows * (cell_h + gap) + gap),
        "#f2f2f2",
    )
    draw = ImageDraw.Draw(sheet)
    bold, small, tip_face = font(14), font(10), font(11)
    draw.text(
        (gap, 14),
        "Current icon (left) and proposed SF Symbol (right). Green Exact, amber"
        " Close, red Custom; blue text is the tooltip or menu text.",
        font=font(18),
        fill="#222",
    )
    for n, row in enumerate(rows):
        x = gap + (n % columns) * (cell_w + gap)
        y = title_h + gap + (n // columns) * (cell_h + gap)
        draw.rectangle((x, y, x + cell_w, y + cell_h), fill="white")
        colour = FIT_COLOURS.get(row.fit, "#666")
        _centre(draw, (x, y + 6, cell_w), f"#{row.index}  {row.fit}", bold, colour)
        left = x + cell_w // 2 - icon_px - 8
        sheet.paste(icon(row.index, theme_dir, icon_px), (left, y + 28))
        symbol_png = symbol_dir / f"s{row.index}.png"
        if symbol_png.exists():
            with Image.open(symbol_png) as raw:
                sheet.paste(
                    raw.convert("RGB").resize((icon_px, icon_px)), (x + cell_w // 2 + 8, y + 28)
                )
        else:
            label = "custom" if row.fit == "Custom" else "none"
            draw.text((x + cell_w // 2 + 16, y + 52), label, font=bold, fill=colour)
        _centre(draw, (x, y + 98, cell_w), row.symbol or "", small, "#333")
        tip = "(no tooltip)" if row.tooltip == "—" else row.tooltip
        for k, line in enumerate(_wrap(draw, tip, tip_face, cell_w - 12)[:4]):
            _centre(draw, (x, y + 116 + k * 14, cell_w), line, tip_face, "#1f4e99")
    return sheet


def render_symbols(rows: list[Row], out_dir: Path) -> None:
    listing = out_dir / "symbols.tsv"
    listing.write_text("".join(f"{r.index}\t{r.symbol}\n" for r in rows if r.symbol))
    subprocess.run(["xcrun", "swift", str(RENDERER), str(listing), str(out_dir)], check=True)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT / "build" / "icon-review")
    parser.add_argument(
        "--contact-sheet", type=Path, help="also write the contact sheet to this path"
    )
    args = parser.parse_args(argv)
    args.out.mkdir(parents=True, exist_ok=True)
    sheet = contact_sheet()
    sheet.save(args.out / "contact-sheet.png", optimize=True)
    if args.contact_sheet:
        sheet.save(args.contact_sheet, optimize=True)
    print(f"wrote {args.out / 'contact-sheet.png'}")
    if sys.platform != "darwin":
        print("skipped comparison sheet: SF Symbols need macOS")
        return 0
    rows = load_rows()
    with tempfile.TemporaryDirectory() as tmp:
        render_symbols(rows, Path(tmp))
        comparison_sheet(rows, Path(tmp)).save(args.out / "comparison-sheet.png", optimize=True)
    print(f"wrote {args.out / 'comparison-sheet.png'} (local review only; do not commit)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
