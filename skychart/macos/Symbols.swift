// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit

/// Draws SF Symbols for the theme icon slots listed in `SymbolMap`.
///
/// Apple's licence allows SF Symbols only in apps for Apple platforms and does not
/// allow redistributing rendered images, so Celeste draws them at run time. Every
/// other icon, and every icon on other systems, keeps the PNG theme.
@objc(CDCSymbolImages)
final class SymbolImages: NSObject {
    /// Whether this system can draw the mapped symbols (macOS 13 and later).
    @objc static var available: Bool {
        if #available(macOS 13, *) { return true }
        return false
    }

    /// PNG data for the symbol mapped to `index`, `pixels` wide and high, drawn light
    /// for dark backgrounds or dark for light ones. Returns nil when the index has no
    /// symbol, the system is older than macOS 13, or the symbol cannot be drawn.
    @objc static func pngData(index: Int, pixels: Int, light: Bool) -> Data? {
        guard available, pixels > 0, pixels <= 512, let name = SymbolMap.names[index] else {
            return nil
        }
        let configuration = NSImage.SymbolConfiguration(
            pointSize: CGFloat(pixels), weight: .regular)
        guard
            let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
                .withSymbolConfiguration(configuration)
        else { return nil }
        let colour = tint(index: index, light: light)
        return png(pixels: pixels) { side in
            let box = side * 0.875
            let size = symbol.size
            let scale = min(box / size.width, box / size.height)
            let target = NSRect(
                x: (side - size.width * scale) / 2, y: (side - size.height * scale) / 2,
                width: size.width * scale, height: size.height * scale)
            let tinted = NSImage(size: size, flipped: false) { rect in
                symbol.draw(in: rect)
                colour.set()
                rect.fill(using: .sourceAtop)
                return true
            }
            tinted.draw(in: target)
        }
    }

    /// Red for off-state icons; otherwise light for dark backgrounds or dark for light ones.
    static func tint(index: Int, light: Bool) -> NSColor {
        if SymbolMap.offState.contains(index) { return .systemRed }
        return light ? NSColor(white: 1, alpha: 0.9) : NSColor(white: 0, alpha: 0.8)
    }

    /// PNG data for a transparent square bitmap `pixels` wide, drawn by `draw`, which
    /// gets the side length.
    static func png(pixels: Int, draw: (CGFloat) -> Void) -> Data? {
        guard
            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
            let context = NSGraphicsContext(bitmapImageRep: rep)
        else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        context.imageInterpolation = .high
        draw(CGFloat(pixels))
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }
}
