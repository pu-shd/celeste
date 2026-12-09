// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
//
// Render SF Symbols to PNG files for local review only. Apple's licence does not
// allow redistributing the output, so never commit it.
//
// Usage: xcrun swift render_symbols.swift <index-tab-symbol.tsv> <output-dir> [pixels]
// Writes <output-dir>/s<index>.png. Exits 1 if any symbol is unknown.
import AppKit

let args = CommandLine.arguments
guard args.count >= 3 else {
    FileHandle.standardError.write(
        "usage: render_symbols.swift <tsv> <output-dir> [pixels]\n".data(using: .utf8)!)
    exit(2)
}
let pixels = args.count > 3 ? Int(args[3]) ?? 64 : 64
let input = try String(contentsOfFile: args[1], encoding: .utf8)
var missing: [String] = []

for line in input.split(separator: "\n") {
    let fields = line.split(separator: "\t").map(String.init)
    guard fields.count == 2 else { continue }
    let (index, name) = (fields[0], fields[1])
    let config = NSImage.SymbolConfiguration(pointSize: CGFloat(pixels) * 0.62, weight: .regular)
    guard
        let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
    else {
        missing.append(name)
        continue
    }
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.white.setFill()
    NSRect(x: 0, y: 0, width: pixels, height: pixels).fill()
    let size = symbol.size
    let box = CGFloat(pixels) * 0.875
    let scale = min(box / size.width, box / size.height, 1)
    let (width, height) = (size.width * scale, size.height * scale)
    let tinted = NSImage(size: size, flipped: false) { rect in
        symbol.draw(in: rect)
        NSColor(white: 0.2, alpha: 1).set()
        rect.fill(using: .sourceAtop)
        return true
    }
    tinted.draw(
        in: NSRect(
            x: (CGFloat(pixels) - width) / 2, y: (CGFloat(pixels) - height) / 2,
            width: width, height: height))
    NSGraphicsContext.restoreGraphicsState()
    let url = URL(fileURLWithPath: args[2]).appendingPathComponent("s\(index).png")
    try rep.representation(using: .png, properties: [:])!.write(to: url)
}

if !missing.isEmpty {
    FileHandle.standardError.write(
        "unknown symbols: \(missing.joined(separator: ", "))\n".data(using: .utf8)!)
    exit(1)
}
