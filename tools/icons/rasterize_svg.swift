// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
//
// Render SVG files to square PNG files with AppKit's SVG support.
// Usage: xcrun swift tools/icons/rasterize_svg.swift <pixels> <out-dir> <svg>...
// Writes <out-dir>/<svg file name without extension>.png for each SVG.
import AppKit

let arguments = CommandLine.arguments
guard arguments.count >= 4, let pixels = Int(arguments[1]), pixels > 0, pixels <= 4096 else {
    let usage = "usage: rasterize_svg.swift <pixels> <out-dir> <svg>...\n"
    FileHandle.standardError.write(Data(usage.utf8))
    exit(2)
}
let outDir = URL(fileURLWithPath: arguments[2], isDirectory: true)
var failed = false
for path in arguments.dropFirst(3) {
    let source = URL(fileURLWithPath: path)
    guard let image = NSImage(contentsOf: source),
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0),
        let context = NSGraphicsContext(bitmapImageRep: rep)
    else {
        FileHandle.standardError.write(Data("cannot render \(path)\n".utf8))
        failed = true
        continue
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    let name = source.deletingPathExtension().lastPathComponent + ".png"
    guard let data = rep.representation(using: .png, properties: [:]) else {
        failed = true
        continue
    }
    do {
        try data.write(to: outDir.appendingPathComponent(name))
    } catch {
        FileHandle.standardError.write(Data("cannot write \(name): \(error)\n".utf8))
        failed = true
    }
}
exit(failed ? 1 : 0)
