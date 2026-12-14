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

    /// How a toolbar icon is drawn. Pascal passes the raw values.
    enum IconState: Int {
        /// Dark on light backgrounds, light on dark ones.
        case normal = 0
        /// In the accent colour, for a button that is on, drawn over `drawBackground`.
        case selected = 1
        /// Faded, for a disabled button or a button in an inactive window.
        case faded = 2
    }

    /// Opacity of a faded icon, as SwiftUI draws a disabled toolbar button.
    static let fadedOpacity: CGFloat = 0.3

    /// PNG data for the symbol mapped or traced for `index`, `pixels` wide and high,
    /// drawn light for dark backgrounds or dark for light ones. Returns nil when the
    /// index has no symbol, the system is older than macOS 13, or the symbol cannot be
    /// drawn.
    @objc static func pngData(index: Int, pixels: Int, light: Bool) -> Data? {
        pngData(index: index, pixels: pixels, light: light, state: IconState.normal.rawValue)
    }

    /// Like `pngData(index:pixels:light:)`, in an `IconState`. A selected icon is in
    /// the accent colour in every layer, as in toolbar toggles in Xcode and Finder.
    @objc static func pngData(index: Int, pixels: Int, light: Bool, state: Int) -> Data? {
        guard available, pixels > 0, pixels <= 512, let state = IconState(rawValue: state)
        else { return nil }
        let colour = state == .selected ? accent(light: light) : tint(index: index, light: light)
        let opacity = state == .faded ? fadedOpacity : 1
        guard let name = SymbolMap.names[index] else {
            return CustomSymbols.layers[index].flatMap {
                customPNG(
                    $0, pixels: pixels, tint: colour, monochrome: state == .selected,
                    opacity: opacity)
            }
        }
        let configuration = NSImage.SymbolConfiguration(
            pointSize: CGFloat(pixels), weight: .regular)
        guard
            let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
                .withSymbolConfiguration(configuration)
        else { return nil }
        return png(pixels: pixels, opacity: opacity) { side in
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

    /// The icon for `index` in a window's native toolbar, `points` high, or nil when
    /// the index has no symbol. Single-colour icons are templates, so the toolbar
    /// tints them for its state; icons with colour layers, and the red off-state
    /// icons, keep their colours.
    static func toolbarImage(index: Int, points: CGFloat) -> NSImage? {
        guard available else { return nil }
        if let name = SymbolMap.names[index] {
            let configuration = NSImage.SymbolConfiguration(pointSize: points, weight: .regular)
            guard
                let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
                    .withSymbolConfiguration(configuration)
            else { return nil }
            if !SymbolMap.offState.contains(index) {
                symbol.isTemplate = true
                return symbol
            }
            let tinted = NSImage(size: symbol.size, flipped: false) { rect in
                symbol.draw(in: rect)
                NSColor.systemRed.set()
                rect.fill(using: .sourceAtop)
                return true
            }
            tinted.isTemplate = false
            return tinted
        }
        guard let layers = CustomSymbols.layers[index] else { return nil }
        let side = points * 1.25
        let plain = layers.allSatisfy { $0.colour == "primary" || $0.colour == "secondary" }
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            // Drawn when shown, so label colours follow the window's appearance.
            let scale = rect.width / CGFloat(CustomSymbols.box)
            let transform = AffineTransform(
                m11: scale, m12: 0, m21: 0, m22: -scale, tX: 0,
                tY: rect.height + CGFloat(CustomSymbols.top) * scale)
            for layer in layers {
                guard let path = bezierPath(layer.path) else { return false }
                path.transform(using: transform)
                layerColour(layer.colour, tint: plain ? .black : .labelColor).setFill()
                path.fill()
            }
            return true
        }
        image.isTemplate = plain
        return image
    }

    /// Backgrounds drawn behind a toolbar icon. Pascal passes the raw values.
    enum Background: Int {
        /// A button that is on: a light neutral fill under the accent-coloured icon.
        case selected = 1
        /// A disabled button that is on.
        case selectedDisabled = 2
        /// A button that is on, in a window that is not the key window.
        case selectedInactive = 3
        /// The pointer is over the button.
        case hover = 4
        /// The button is being pressed.
        case pressed = 5
    }

    /// Draws a toolbar button background as a capsule filling the rectangle, in the
    /// current graphics state of `context`. `dark` picks the dark appearance. Every
    /// fill is neutral, so an on button is marked by its accent-coloured icon and a
    /// light capsule, as in toolbar toggles in Xcode and Finder.
    @objc static func drawBackground(
        _ context: CGContext, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat,
        kind: Int, dark: Bool
    ) {
        guard width > 0, height > 0, let kind = Background(rawValue: kind),
            let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        else { return }
        let neutral: NSColor = dark ? .white : .black
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        appearance.performAsCurrentDrawingAppearance {
            let fill: NSColor
            switch kind {
            case .selected: fill = neutral.withAlphaComponent(0.1)
            case .selectedDisabled: fill = neutral.withAlphaComponent(0.06)
            case .selectedInactive: fill = neutral.withAlphaComponent(0.1)
            case .hover: fill = neutral.withAlphaComponent(0.06)
            case .pressed: fill = neutral.withAlphaComponent(0.12)
            }
            fill.setFill()
            let rect = NSRect(x: x, y: y, width: width, height: height)
            let radius = min(width, height) / 2
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    /// A traced symbol fills the square as its source icon fills the theme's icon box,
    /// so icons drawn smaller in the theme, such as fewer stars, stay smaller.
    /// `monochrome` draws accent layers in the tint too.
    static func customPNG(
        _ layers: [(colour: String, path: String)], pixels: Int, tint: NSColor,
        monochrome: Bool = false, opacity: CGFloat = 1
    ) -> Data? {
        let paths = layers.compactMap { layer in
            bezierPath(layer.path).map {
                (
                    colour: layerColour(
                        monochrome && layer.colour != "secondary" ? "primary" : layer.colour,
                        tint: tint),
                    path: $0
                )
            }
        }
        guard paths.count == layers.count else { return nil }
        return png(pixels: pixels, opacity: opacity) { side in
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

    /// The accent colour for light icons on dark backgrounds or dark icons on light ones.
    static func accent(light: Bool) -> NSColor {
        var colour = NSColor.controlAccentColor
        NSAppearance(named: light ? .darkAqua : .aqua)?.performAsCurrentDrawingAppearance {
            colour = NSColor.controlAccentColor.usingColorSpace(.sRGB) ?? colour
        }
        return colour
    }

    /// Red for off-state icons; otherwise light for dark backgrounds or dark for light ones.
    static func tint(index: Int, light: Bool) -> NSColor {
        if SymbolMap.offState.contains(index) { return .systemRed }
        return light ? NSColor(white: 1, alpha: 0.9) : NSColor(white: 0, alpha: 0.8)
    }

    /// PNG data for a transparent square bitmap `pixels` wide, drawn by `draw`, which
    /// gets the side length, and composited at `opacity`.
    static func png(pixels: Int, opacity: CGFloat = 1, draw: (CGFloat) -> Void) -> Data? {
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
        // One transparency layer fades the whole icon evenly, overlaps included.
        context.cgContext.setAlpha(opacity)
        context.cgContext.beginTransparencyLayer(auxiliaryInfo: nil)
        draw(CGFloat(pixels))
        context.cgContext.endTransparencyLayer()
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }
}
