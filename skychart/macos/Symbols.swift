// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit

/// Draws SF Symbols for the theme icon slots listed in `SymbolMap`, and the symbols
/// traced from the theme for the slots in `CustomSymbols`.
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

    /// PNG data for the symbol mapped or traced for `index`, `pixels` wide and high,
    /// drawn light for dark backgrounds or dark for light ones. Returns nil when the
    /// index has no symbol, the system is older than macOS 13, or the symbol cannot be
    /// drawn.
    @objc static func pngData(index: Int, pixels: Int, light: Bool) -> Data? {
        guard available, pixels > 0, pixels <= 512 else { return nil }
        guard let name = SymbolMap.names[index] else {
            return CustomSymbols.layers[index].flatMap {
                customPNG($0, pixels: pixels, tint: tint(index: index, light: light))
            }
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

    /// A traced symbol fills the square as its source icon fills the theme's icon box,
    /// so icons drawn smaller in the theme, such as fewer stars, stay smaller.
    static func customPNG(
        _ layers: [(colour: String, path: String)], pixels: Int, tint: NSColor
    ) -> Data? {
        let paths = layers.compactMap { layer in
            bezierPath(layer.path).map { (colour: layerColour(layer.colour, tint: tint), path: $0) }
        }
        guard paths.count == layers.count else { return nil }
        return png(pixels: pixels) { side in
            // Path y grows downwards from CustomSymbols.top; AppKit y grows upwards.
            let scale = side / CGFloat(CustomSymbols.box)
            let transform = AffineTransform(
                m11: scale, m12: 0, m21: 0, m22: -scale, tX: 0,
                tY: side + CGFloat(CustomSymbols.top) * scale)
            for layer in paths {
                layer.path.transform(using: transform)
                layer.colour.setFill()
                layer.path.fill()
            }
        }
    }

    /// The tint for primary layers, the tint at half its opacity for secondary layers,
    /// and the named system colour for accent layers.
    static func layerColour(_ name: String, tint: NSColor) -> NSColor {
        switch name {
        case "secondary": return tint.withAlphaComponent(tint.alphaComponent * 0.5)
        case "systemRedColor": return .systemRed
        case "systemOrangeColor": return .systemOrange
        case "systemYellowColor": return .systemYellow
        case "systemGreenColor": return .systemGreen
        case "systemBlueColor": return .systemBlue
        case "systemPurpleColor": return .systemPurple
        default: return tint
        }
    }

    /// A path from SVG path data that uses absolute M, L, C and Z commands only, as the
    /// tracer writes them. Returns nil for anything else.
    static func bezierPath(_ data: String) -> NSBezierPath? {
        var tokens: [Substring] = []
        var start: String.Index?
        for index in data.indices {
            let character = data[index]
            if character.isLetter || character == " " {
                if let begin = start { tokens.append(data[begin..<index]) }
                start = nil
                if character.isLetter { tokens.append(data[index...index]) }
            } else if start == nil {
                start = index
            }
        }
        if let begin = start { tokens.append(data[begin...]) }
        let path = NSBezierPath()
        var position = 0
        func point() -> NSPoint? {
            guard position + 1 < tokens.count, let x = Double(tokens[position]),
                let y = Double(tokens[position + 1])
            else { return nil }
            position += 2
            return NSPoint(x: x, y: y)
        }
        while position < tokens.count {
            let command = tokens[position]
            position += 1
            switch command {
            case "M":
                guard let to = point() else { return nil }
                path.move(to: to)
            case "L":
                guard let to = point() else { return nil }
                path.line(to: to)
            case "C":
                guard let control1 = point(), let control2 = point(), let to = point() else {
                    return nil
                }
                path.curve(to: to, controlPoint1: control1, controlPoint2: control2)
            case "Z":
                path.close()
            default:
                return nil
            }
        }
        return path.isEmpty ? nil : path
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
