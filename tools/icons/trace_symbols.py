# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Trace custom SF Symbols for the theme icons that no system symbol matches.

For each row marked Custom in docs/specs/sf-symbols-icon-map.md, this renders the
22 px daylight SVG from tools/data/Themes/src at high resolution, splits it into a
dark grey layer, a light grey layer and one layer per accent colour, traces each
layer with potrace, and writes an SF Symbols template into
skychart/macos/Symbols.xcassets. It also writes the traced paths into
skychart/macos/CustomSymbols.swift, which the app draws on macOS.

Rendering the SVG needs AppKit, so ``--write`` and ``--check`` run only on macOS:

    .venv/bin/python -m tools.icons.trace_symbols --write
    .venv/bin/python -m tools.icons.trace_symbols --check
    .venv/bin/python -m tools.icons.trace_symbols --sheet build/icon-review/traced.png
"""

from __future__ import annotations

import argparse
import colorsys
import json
import re
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import potrace
from numpy.typing import NDArray

from tools.icons.icon_map import ROOT, Row, load_rows

SOURCE_DIR = ROOT / "tools" / "data" / "Themes" / "src" / "svg" / "daylight" / "22x22"
ASSETS = ROOT / "skychart" / "macos" / "Symbols.xcassets"
DEP5 = ROOT / ".reuse" / "dep5"
RASTERIZER = ROOT / "tools" / "icons" / "rasterize_svg.swift"
SWIFT_PATH = ROOT / "skychart" / "macos" / "CustomSymbols.swift"

PIXELS = 704  # 32 times the 22 px source, so potrace sees smooth edges.
BOX = 88.0  # Symbol units for the 22 px icon box, at 100 pt in the template.
CAP_MIDDLE = -35.23  # Middle of the Regular-M cap height, in template units.
LEFT = 1400.0  # Template x of the Regular-M left margin.
BASELINE = 1126.0  # Template y of the Regular-M baseline.
MIN_LAYER = 0.002  # Accent layers smaller than this share of the icon are noise.

# Accent hues, in degrees, mapped to the system colour the layer is named after.
HUES = (
    (20, "systemRedColor"),
    (45, "systemOrangeColor"),
    (70, "systemYellowColor"),
    (170, "systemGreenColor"),
    (260, "systemBlueColor"),
    (335, "systemPurpleColor"),
    (360, "systemRedColor"),
)
JSON_LICENSE = (
    "SPDX-License-Identifier: GPL-3.0-or-later\nSPDX-FileCopyrightText: 2026 Celeste contributors\n"
)


@dataclass(frozen=True)
class Layer:
    # "primary" for dark grey artwork, "secondary" for light grey fills, or a
    # system colour name for an accent.
    colour: str
    mask: NDArray[np.bool_]


@dataclass(frozen=True)
class Licence:
    copyright: str
    identifier: str


def symbol_name(theme: str) -> str:
    """Custom symbol name for a theme icon, for example celeste.telescope.move."""
    return "celeste." + theme.lower().replace("-", ".")


def custom_rows(rows: Iterable[Row] | None = None) -> list[Row]:
    return [r for r in (rows if rows is not None else load_rows()) if r.fit == "Custom"]


def accent_colour(hue_degrees: float) -> str:
    for limit, name in HUES:
        if hue_degrees < limit:
            return name
    return "systemRedColor"


def _shifted(mask: NDArray[np.bool_], radius: int, combine: str) -> NDArray[np.bool_]:
    size = mask.shape
    padded = np.pad(mask, radius, constant_values=False)
    out = np.full(size, combine == "all")
    for dy in range(2 * radius + 1):
        for dx in range(2 * radius + 1):
            window = padded[dy : dy + size[0], dx : dx + size[1]]
            out = (out & window) if combine == "all" else (out | window)
    return out


def opening(mask: NDArray[np.bool_], radius: int) -> NDArray[np.bool_]:
    """Remove parts of a mask narrower than 2 * radius + 1 pixels."""
    return _shifted(_shifted(mask, radius, "all"), radius, "any")


def layers(rgba: NDArray[np.uint8]) -> list[Layer]:
    """Split a rendered icon into layers: dark grey artwork (primary), translucent or
    light grey fills (secondary), and one layer per accent colour.

    Transparent pixels and opaque near-white pixels are background, so white
    knock-outs in the artwork stay open in the symbol.
    """
    pixels = rgba.astype(np.float64) / 255.0
    rgb, alpha = pixels[..., :3], pixels[..., 3]
    high, low = rgb.max(axis=2), rgb.min(axis=2)
    saturation = np.where(high > 0, (high - low) / np.maximum(high, 1e-9), 0.0)
    opaque = alpha >= 0.5
    white = (low > 0.8) & (saturation < 0.2)
    accent = opaque & ~white & (saturation > 0.35) & (high > 0.25)
    grey = (alpha >= 0.25) & ~white & ~(saturation > 0.35)
    # Half-transparent or light fills, without the soft edges of solid artwork.
    secondary = opening(grey & ((alpha < 0.75) | (high >= 0.55)), radius=3)
    found: dict[str, NDArray[np.bool_]] = {}
    primary = grey & opaque & ~secondary & ~accent
    if primary.any():
        found["primary"] = primary
    if secondary.any():
        found["secondary"] = secondary
    ys, xs = np.nonzero(accent)
    for y, x in zip(ys, xs, strict=True):
        hue = colorsys.rgb_to_hsv(*rgb[y, x])[0] * 360
        name = accent_colour(hue)
        if name not in found:
            found[name] = np.zeros(accent.shape, dtype=bool)
        found[name][y, x] = True
    area = rgba.shape[0] * rgba.shape[1]
    keep = [
        Layer(name, mask)
        for name, mask in found.items()
        if name == "primary" or mask.sum() >= MIN_LAYER * area
    ]
    # Dark grey, then light grey, then accents in a stable order.
    order = {"primary": 0, "secondary": 1}
    return sorted(keep, key=lambda layer: (order.get(layer.colour, 2), layer.colour))


def _point(x: float, y: float, scale: float) -> str:
    return f"{x * scale:.2f} {CAP_MIDDLE - BOX / 2 + y * scale:.2f}"


def trace(mask: NDArray[np.bool_]) -> str:
    """Trace a mask into SVG path data in template units, origin at the left margin
    on the baseline. potrace gives holes the opposite winding, so nonzero fill works."""
    scale = BOX / mask.shape[1]
    # potrace treats true pixels as background.
    curves = potrace.Bitmap(~mask).trace(
        turdsize=16, alphamax=1.0, opticurve=True, opttolerance=0.2
    )
    parts: list[str] = []
    for curve in curves:
        start = curve.start_point
        parts.append("M" + _point(start.x, start.y, scale))
        for segment in curve:
            end = segment.end_point
            if segment.is_corner:
                corner = segment.c
                parts.append(
                    "L" + _point(corner.x, corner.y, scale) + "L" + _point(end.x, end.y, scale)
                )
            else:
                c1, c2 = segment.c1, segment.c2
                parts.append(
                    "C"
                    + _point(c1.x, c1.y, scale)
                    + " "
                    + _point(c2.x, c2.y, scale)
                    + " "
                    + _point(end.x, end.y, scale)
                )
        parts.append("Z")
    return "".join(parts)


def classes(index: int, colour: str) -> str:
    """SF Symbols rendering-mode annotations for one layer."""
    multicolor = "tintColor" if colour in ("primary", "secondary") else colour
    hierarchy = "primary" if colour == "primary" else "secondary"
    return f"monochrome-{index} multicolor-{index}:{multicolor} hierarchical-{index}:{hierarchy}"


_SVG = "{http://www.w3.org/2000/svg}"


def _style(text: str | None) -> dict[str, str]:
    pairs = (item.split(":", 1) for item in (text or "").split(";") if ":" in item)
    return {key.strip(): value.strip() for key, value in pairs}


def normalize_svg(source: str) -> str:
    """Make Inkscape text render in AppKit as it does in Inkscape.

    AppKit ignores a font size set on a tspan and uses the text element's, which
    draws the text several times too large, so each tspan's style moves onto its
    text element. AppKit also ignores the bold keyword and the generic sans-serif
    family, so they become a numeric weight and Arial."""
    for prefix, uri in re.findall(r'xmlns:?(\w*)="([^"]+)"', source):
        ET.register_namespace(prefix, uri)
    root = ET.fromstring(source)
    for text in root.iter(f"{_SVG}text"):
        merged = _style(text.get("style"))
        for span in text.iter(f"{_SVG}tspan"):
            merged.update(_style(span.get("style")))
        merged.pop("-inkscape-font-specification", None)
        # AppKit ignores weight keywords and the generic family name.
        weight = {"bold": "700", "normal": "400"}.get(merged.get("font-weight", ""))
        if weight:
            merged["font-weight"] = weight
        if merged.get("font-family") == "sans-serif":
            merged["font-family"] = "Arial"
        style = ";".join(f"{key}:{value}" for key, value in merged.items())
        text.set("style", style)
        for span in text.iter(f"{_SVG}tspan"):
            span.set("style", style)
    return ET.tostring(root, encoding="unicode")


def source_licence(theme: str, dep5: Path = DEP5) -> Licence:
    """Copyright and licence of the source SVG, from .reuse/dep5."""
    target = f"tools/data/Themes/src/svg/daylight/22x22/{theme}.svg"
    for block in dep5.read_text().split("\n\n"):
        files: list[str] = []
        copyright_text = identifier = ""
        in_files = False
        for line in block.splitlines():
            if line.startswith("Files:"):
                files.extend(line[len("Files:") :].split())
                in_files = True
            elif line.startswith(" ") and in_files:
                files.extend(line.split())
            else:
                in_files = False
                if line.startswith("Copyright:"):
                    copyright_text = line[len("Copyright:") :].strip()
                elif line.startswith("License:"):
                    identifier = line[len("License:") :].strip()
        if target in files:
            return Licence(copyright_text, identifier)
    raise LookupError(f"no licence for {target} in {dep5}")


def template(name: str, theme: str, traced: list[tuple[str, str]], licence: Licence) -> str:
    """An SF Symbols template with the Regular-M glyph only. AppKit draws the
    symbol at regular weight and medium scale."""
    copyrights = [c.strip() for c in licence.copyright.split(";") if c.strip()]
    spdx = [f"<!-- SPDX-License-Identifier: {licence.identifier} -->"]
    spdx += [f"<!-- SPDX-FileCopyrightText: {c.removeprefix('Copyright ')} -->" for c in copyrights]
    spdx.append("<!-- SPDX-FileCopyrightText: 2026 Celeste contributors -->")
    paths = "\n".join(
        f'   <path class="{classes(i, colour)}" d="{d}"/>' for i, (colour, d) in enumerate(traced)
    )
    right = LEFT + BOX
    guide = "fill:none;stroke:#27AAE1;opacity:1;stroke-width:0.5;"
    margin = "fill:none;stroke:#00AEEF;stroke-width:0.5;opacity:1.0;"
    lines = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        *spdx,
        f"<!-- Traced from tools/data/Themes/src/svg/daylight/22x22/{theme}.svg"
        " by tools/icons/trace_symbols.py. Do not edit; run the tracer. -->",
        '<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN"'
        ' "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">',
        '<svg version="1.1" xmlns="http://www.w3.org/2000/svg"'
        ' xmlns:xlink="http://www.w3.org/1999/xlink" width="3300" height="2200">',
        ' <g id="Notes">',
        '  <rect height="2200" id="artboard" style="fill:white;opacity:1" width="3300"'
        ' x="0" y="0"/>',
        '  <text style="stroke:none;fill:black;font-family:sans-serif;font-size:13;"'
        f' transform="matrix(1 0 0 1 263 322)">{name}</text>',
        '  <text id="template-version" style="stroke:none;fill:black;font-family:sans-serif;'
        'font-size:13;text-anchor:end;" transform="matrix(1 0 0 1 3036 1933)">'
        "Template v.3.0</text>",
        " </g>",
        ' <g id="Guides">',
    ]
    for size, baseline in (("S", 696.0), ("M", BASELINE), ("L", 1556.0)):
        cap = baseline - 70.459
        lines.append(
            f'  <line id="Baseline-{size}" style="{guide}" x1="263" x2="3036"'
            f' y1="{baseline:g}" y2="{baseline:g}"/>'
        )
        lines.append(
            f'  <line id="Capline-{size}" style="{guide}" x1="263" x2="3036"'
            f' y1="{cap:g}" y2="{cap:g}"/>'
        )
    lines += [
        f'  <line id="left-margin-Regular-M" style="{margin}" x1="{LEFT:g}" x2="{LEFT:g}"'
        ' y1="1030" y2="1150"/>',
        f'  <line id="right-margin-Regular-M" style="{margin}" x1="{right:g}" x2="{right:g}"'
        ' y1="1030" y2="1150"/>',
        " </g>",
        ' <g id="Symbols">',
        f'  <g id="Regular-M" transform="matrix(1 0 0 1 {LEFT:g} {BASELINE:g})">',
        paths,
        "  </g>",
        " </g>",
        "</svg>",
        "",
    ]
    return "\n".join(lines)


def contents(name: str) -> str:
    document = {
        "info": {"author": "xcode", "version": 1},
        "symbols": [{"filename": f"{name}.svg", "idiom": "universal"}],
    }
    return json.dumps(document, indent=2) + "\n"


CATALOG_CONTENTS = json.dumps({"info": {"author": "xcode", "version": 1}}, indent=2) + "\n"


def rasterize(themes: list[str], out: Path, pixels: int = PIXELS) -> dict[str, Path]:
    if sys.platform != "darwin":
        raise SystemExit("rendering the SVG sources needs AppKit; run this on macOS")
    sources = []
    for theme in themes:
        normalized = out / f"{theme}.svg"
        normalized.write_text(normalize_svg((SOURCE_DIR / f"{theme}.svg").read_text()))
        sources.append(str(normalized))
    subprocess.run(["xcrun", "swift", str(RASTERIZER), str(pixels), str(out), *sources], check=True)
    return {theme: out / f"{theme}.png" for theme in themes}


def load_rgba(path: Path) -> NDArray[np.uint8]:
    from PIL import Image

    with Image.open(path) as image:
        return np.asarray(image.convert("RGBA"))


def build_catalog(rows: list[Row], out: Path) -> dict[str, list[str]]:
    """Write the asset catalog to ``out``; return each symbol's layer colours."""
    out.mkdir(parents=True)
    (out / "Contents.json").write_text(CATALOG_CONTENTS)
    (out / "Contents.json.license").write_text(JSON_LICENSE)
    palettes: dict[str, list[str]] = {}
    with tempfile.TemporaryDirectory() as scratch:
        rendered = rasterize([r.theme for r in rows], Path(scratch))
        for row in rows:
            name = symbol_name(row.theme)
            found = layers(load_rgba(rendered[row.theme]))
            traced = [(layer.colour, trace(layer.mask)) for layer in found]
            folder = out / f"{name}.symbolset"
            folder.mkdir()
            licence = source_licence(row.theme)
            (folder / f"{name}.svg").write_text(template(name, row.theme, traced, licence))
            (folder / "Contents.json").write_text(contents(name))
            (folder / "Contents.json.license").write_text(JSON_LICENSE)
            palettes[name] = [layer.colour for layer in found]
    return palettes


def _tree(root: Path) -> dict[str, bytes]:
    return {
        str(p.relative_to(root)): p.read_bytes() for p in sorted(root.rglob("*")) if p.is_file()
    }


_LAYER = re.compile(r'class="monochrome-(\d+) multicolor-\d+:(\w+) hierarchical-\d+:(\w+)')


def palette(svg_text: str) -> list[str]:
    """Layer colours of a traced template, in layer order."""
    found = sorted((int(i), colour, level) for i, colour, level in _LAYER.findall(svg_text))
    return [level if colour == "tintColor" else colour for _, colour, level in found]


_PATH = re.compile(
    r'<path class="monochrome-\d+ multicolor-\d+:(\w+) hierarchical-\d+:(\w+)[^"]*" d="([^"]*)"'
)


def layer_paths(svg_text: str) -> list[tuple[str, str]]:
    """(colour, path data) for each layer of a traced template, back to front. The
    colour is primary, secondary or a system colour name, as in ``layers``."""
    return [
        (level if colour == "tintColor" else colour, d)
        for colour, level, d in _PATH.findall(svg_text)
    ]


def swift_symbols(rows: list[Row], assets: Path = ASSETS) -> str:
    """Swift source with each traced symbol's layers, for skychart/macos/Symbols.swift.

    The build machines have the Command Line Tools but not Xcode's actool, so the
    app draws the template paths itself instead of loading a compiled catalog."""
    licences = [source_licence(row.theme) for row in rows]
    identifiers = sorted({"GPL-3.0-or-later", *(lic.identifier for lic in licences)})
    holders = sorted(
        {
            c.strip().removeprefix("Copyright ")
            for lic in licences
            for c in lic.copyright.split(";")
            if c.strip()
        }
    )
    lines = [
        f"// SPDX-License-Identifier: {' AND '.join(identifiers)}",
        *(f"// SPDX-FileCopyrightText: {holder}" for holder in holders),
        "// SPDX-FileCopyrightText: 2026 Celeste contributors",
        "// Generated by tools/icons/trace_symbols.py from skychart/macos/Symbols.xcassets,",
        "// which it traces from the theme SVGs; each entry names its source and licence.",
        "// Do not edit; run: .venv/bin/python -m tools.icons.trace_symbols --write",
        "",
        "enum CustomSymbols {",
        "    /// Width and height of the source icon box in path units.",
        f"    static let box = {BOX!r}",
        "    /// Path y of the top of the source icon box; y grows downwards.",
        f"    static let top = {CAP_MIDDLE - BOX / 2:.2f}",
        "",
        "    /// Theme icon index to the traced layers, back to front. A layer's colour is",
        "    /// primary, secondary or a system colour name such as systemRedColor.",
        "    static let layers: [Int: [(colour: String, path: String)]] = [",
    ]
    for row, licence in sorted(zip(rows, licences, strict=True), key=lambda p: p[0].index):
        name = symbol_name(row.theme)
        svg = (assets / f"{name}.symbolset" / f"{name}.svg").read_text()
        lines.append(f"        // {row.theme}.svg, {licence.identifier}")
        lines.append(f"        {row.index}: [")
        lines += [f'            ("{colour}", "{d}"),' for colour, d in layer_paths(svg)]
        lines.append("        ],")
    lines += ["    ]", "}", ""]
    return "\n".join(lines)


def preview_svg(svg_text: str) -> str:
    """The Regular-M glyph alone, filled in its colours, for review sheets."""
    fills = {
        "primary": "#333333",
        "secondary": "#a6a6a6",
        "systemRedColor": "#ff3b30",
        "systemOrangeColor": "#ff9500",
        "systemYellowColor": "#ffcc00",
        "systemGreenColor": "#28cd41",
        "systemBlueColor": "#007aff",
        "systemPurpleColor": "#af52de",
    }
    top = CAP_MIDDLE - BOX / 2
    body = "".join(f'<path fill="{fills[colour]}" d="{d}"/>' for colour, d in layer_paths(svg_text))
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" '
        f'viewBox="0 {top:.2f} {BOX:g} {BOX:g}" width="{BOX:g}" height="{BOX:g}">{body}</svg>'
    )


def sheet(out: Path) -> None:
    """Each original 32 px icon next to its traced symbol, at the same size."""
    from PIL import Image, ImageDraw

    rows = custom_rows()
    cell, side = 300, 128
    image = Image.new("RGB", (cell * 3, 170 * ((len(rows) + 2) // 3)), "white")
    draw = ImageDraw.Draw(image)
    with tempfile.TemporaryDirectory() as scratch:
        work = Path(scratch)
        previews = []
        for row in rows:
            name = symbol_name(row.theme)
            svg = (ASSETS / f"{name}.symbolset" / f"{name}.svg").read_text()
            target = work / f"{name}.svg"
            target.write_text(preview_svg(svg))
            previews.append(str(target))
        subprocess.run(
            ["xcrun", "swift", str(RASTERIZER), str(side), str(work), *previews], check=True
        )
        for k, row in enumerate(rows):
            x, y = (k % 3) * cell, (k // 3) * 170
            source = ROOT / "tools/data/Themes/default/daylight/32x32" / f"i{row.index}.png"
            with Image.open(source) as original:
                icon = original.convert("RGBA").resize((side, side), Image.Resampling.LANCZOS)
            image.paste(icon, (x + 10, y + 10), icon)
            with Image.open(work / f"{symbol_name(row.theme)}.png") as traced_png:
                traced_icon = traced_png.convert("RGBA")
            image.paste(traced_icon, (x + 20 + side, y + 10), traced_icon)
            draw.text((x + 10, y + 145), f"{row.index} {row.theme}", fill="black")
    out.parent.mkdir(parents=True, exist_ok=True)
    image.save(out)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--write", action="store_true", help="trace and replace the catalog")
    mode.add_argument("--check", action="store_true", help="fail if the catalog is stale")
    mode.add_argument("--sheet", type=Path, help="write a review sheet PNG")
    args = parser.parse_args(argv)
    if args.sheet:
        sheet(args.sheet)
        print("sheet", args.sheet)
        return 0
    rows = custom_rows()
    with tempfile.TemporaryDirectory() as scratch:
        fresh = Path(scratch) / "Symbols.xcassets"
        build_catalog(rows, fresh)
        swift = swift_symbols(rows, fresh)
        if args.check:
            stale = not ASSETS.exists() or _tree(fresh) != _tree(ASSETS)
            if stale or not SWIFT_PATH.exists() or SWIFT_PATH.read_text() != swift:
                print(
                    "FAILED: Symbols.xcassets or CustomSymbols.swift is stale; run --write",
                    file=sys.stderr,
                )
                return 1
            print(f"OK: {len(rows)} traced symbols match their SVG sources")
            return 0
        if ASSETS.exists():
            shutil.rmtree(ASSETS)
        shutil.copytree(fresh, ASSETS)
        SWIFT_PATH.write_text(swift)
        print(f"wrote {len(rows)} symbols to {ASSETS.relative_to(ROOT)} and {SWIFT_PATH.name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
