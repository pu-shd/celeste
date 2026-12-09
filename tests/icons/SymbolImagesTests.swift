// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
//
// Native test for skychart/macos/Symbols.swift. Build it together with Symbols.swift,
// SymbolMap.swift and CustomSymbols.swift; see scripts/about-credit.sh.
import AppKit

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition {
        failures += 1
        print("FAILED: \(message)")
    }
}

func image(_ data: Data?) -> NSBitmapImageRep? {
    data.flatMap { NSBitmapImageRep(data: $0) }
}

@main
enum SymbolImagesTests {
    static func main() {
        check(SymbolImages.available, "macOS 13 or later should draw symbols")
        check(SymbolMap.names.count > 100, "the map should name the Exact and Close symbols")
        var drawn = 0
        for index in SymbolMap.names.keys.sorted() {
            for pixels in [16, 22, 32, 44, 64] {
                for light in [false, true] {
                    guard
                        let rep = image(
                            SymbolImages.pngData(index: index, pixels: pixels, light: light))
                    else {
                        check(false, "no image for icon \(index) at \(pixels) px")
                        continue
                    }
                    check(
                        rep.pixelsWide == pixels && rep.pixelsHigh == pixels, "icon \(index) size")
                    check(rep.hasAlpha, "icon \(index) needs a transparent background")
                    drawn += 1
                }
            }
        }
        check(CustomSymbols.layers.count == 30, "30 traced custom symbols")
        for index in CustomSymbols.layers.keys.sorted() {
            check(SymbolMap.names[index] == nil, "icon \(index) has a system and a custom symbol")
            for pixels in [16, 22, 32, 44, 64] {
                for light in [false, true] {
                    guard
                        let rep = image(
                            SymbolImages.pngData(index: index, pixels: pixels, light: light))
                    else {
                        check(false, "no custom image for icon \(index) at \(pixels) px")
                        continue
                    }
                    check(
                        rep.pixelsWide == pixels && rep.pixelsHigh == pixels, "icon \(index) size")
                    drawn += 1
                }
            }
        }
        check(
            SymbolImages.pngData(index: 34, pixels: 16, light: false) == nil,
            "unused icon 34 has no symbol")
        check(SymbolImages.pngData(index: 999, pixels: 16, light: false) == nil, "unknown index")
        check(SymbolImages.pngData(index: 0, pixels: 0, light: false) == nil, "zero size")

        // Off-state icons are red; others follow the background.
        func averageColour(_ index: Int, light: Bool) -> (r: CGFloat, g: CGFloat, b: CGFloat) {
            guard let rep = image(SymbolImages.pngData(index: index, pixels: 32, light: light))
            else {
                return (0, 0, 0)
            }
            var (r, g, b, weight): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
            for x in 0..<32 {
                for y in 0..<32 {
                    guard let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB),
                        c.alphaComponent > 0.5
                    else { continue }
                    r += c.redComponent
                    g += c.greenComponent
                    b += c.blueComponent
                    weight += 1
                }
            }
            check(weight > 0, "icon \(index) should have visible pixels")
            return weight > 0 ? (r / weight, g / weight, b / weight) : (0, 0, 0)
        }
        let off = averageColour(16, light: false)
        check(off.r > 0.6 && off.g < 0.4, "off-state icon 16 should be red")
        let dark = averageColour(0, light: false)
        check(dark.r < 0.3 && dark.g < 0.3, "daylight icon 0 should be dark")
        let light = averageColour(0, light: true)
        check(light.r > 0.7 && light.g > 0.7, "night icon 0 should be light")

        // Custom symbols keep their accent colours, their light grey fills and the
        // relative size of more/less icons.
        func pixels(_ index: Int, light: Bool = false) -> [NSColor] {
            guard let rep = image(SymbolImages.pngData(index: index, pixels: 64, light: light))
            else {
                check(false, "no image for icon \(index)")
                return []
            }
            var found: [NSColor] = []
            for x in 0..<64 {
                for y in 0..<64 {
                    if let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB),
                        c.alphaComponent > 0.1
                    {
                        found.append(c)
                    }
                }
            }
            return found
        }
        func count(_ colours: [NSColor], _ test: (NSColor) -> Bool) -> Int {
            colours.filter(test).count
        }
        let on = pixels(49)
        check(
            count(on) { $0.greenComponent > 0.6 && $0.redComponent < 0.4 } > 50,
            "connected telescope 49 should have a green light")
        check(
            count(on) { $0.redComponent < 0.3 && $0.greenComponent < 0.3 } > 200,
            "connected telescope 49 should have dark artwork")
        let disconnected = pixels(48)
        check(
            count(disconnected) { $0.redComponent > 0.7 && $0.greenComponent < 0.4 } > 50,
            "disconnected telescope 48 should have a red light")
        let jupiter = pixels(127)
        check(
            count(jupiter) { $0.alphaComponent > 0.2 && $0.alphaComponent < 0.6 } > 200,
            "Jupiter 127 should have translucent bands")
        check(pixels(52).count > pixels(53).count * 3 / 2, "more stars 52 is bigger than 53")
        let night = pixels(61, light: true)
        check(
            count(night) { $0.redComponent > 0.7 && $0.alphaComponent > 0.5 } > 200,
            "night comet 61 should be light")

        // Button states: selected icons are in the accent colour in every layer; faded
        // icons keep their colours at 30% opacity.
        func opaque(_ index: Int, light: Bool, state: Int, raw: Bool = false) -> [NSColor] {
            guard
                let rep = image(
                    SymbolImages.pngData(index: index, pixels: 64, light: light, state: state))
            else {
                check(false, "no state \(state) image for icon \(index)")
                return []
            }
            var found: [NSColor] = []
            for x in 0..<64 {
                for y in 0..<64 {
                    // Raw values are the drawn sRGB components; reading them back
                    // converts from calibrated RGB and shifts the hue.
                    let pixel = rep.colorAt(x: x, y: y)
                    if let c = raw ? pixel : pixel?.usingColorSpace(.deviceRGB),
                        c.alphaComponent > 0.02
                    {
                        found.append(c)
                    }
                }
            }
            return found
        }
        for index in [0, 16, 49, 61, 127] {
            for light in [false, true] {
                let selected = opaque(index, light: light, state: 1, raw: true)
                check(selected.count > 100, "selected icon \(index) should be visible")
                var accent = NSColor.controlAccentColor
                NSAppearance(named: light ? .darkAqua : .aqua)?.performAsCurrentDrawingAppearance {
                    accent = NSColor.controlAccentColor.usingColorSpace(.sRGB) ?? .blue
                }
                // Faint edge pixels lose colour precision to premultiplied alpha.
                let tinted = selected.filter { $0.alphaComponent > 0.5 }.allSatisfy {
                    abs($0.redComponent - accent.redComponent) < 0.08
                        && abs($0.greenComponent - accent.greenComponent) < 0.08
                        && abs($0.blueComponent - accent.blueComponent) < 0.08
                }
                check(tinted, "selected icon \(index) should be in the accent colour")
                let normal = opaque(index, light: light, state: 0)
                let faded = opaque(index, light: light, state: 2)
                let strongest = { (colours: [NSColor]) in
                    colours.map(\.alphaComponent).max() ?? 0
                }
                let ratio = strongest(faded) / max(strongest(normal), 0.01)
                check(
                    abs(ratio - 0.3) < 0.03,
                    "faded icon \(index) should be at 30% opacity, not \(ratio)")
            }
        }
        let fadedOn = opaque(49, light: false, state: 2)
        check(
            fadedOn.contains { $0.greenComponent > 0.6 && $0.redComponent < 0.4 },
            "faded icon 49 should keep its green light")
        check(
            SymbolImages.pngData(index: 0, pixels: 16, light: false, state: 9) == nil,
            "unknown icon state")

        // Backgrounds are neutral capsules; the accent colour is on the icon instead.
        func background(kind: Int, dark: Bool) -> NSBitmapImageRep? {
            guard
                let rep = NSBitmapImageRep(
                    bitmapDataPlanes: nil, pixelsWide: 40, pixelsHigh: 20, bitsPerSample: 8,
                    samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
                let context = NSGraphicsContext(bitmapImageRep: rep)
            else { return nil }
            SymbolImages.drawBackground(
                context.cgContext, x: 0, y: 0, width: 40, height: 20, kind: kind, dark: dark)
            return rep
        }
        func pixel(_ rep: NSBitmapImageRep?, _ x: Int, _ y: Int) -> NSColor {
            rep?.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB) ?? .clear
        }
        for dark in [false, true] {
            check(
                pixel(background(kind: 1, dark: dark), 0, 0).alphaComponent < 0.1,
                "the background should be a capsule with round ends")
            let expected: [Int: CGFloat] = [1: 0.1, 2: 0.06, 3: 0.1, 4: 0.06, 5: 0.12]
            for (kind, alpha) in expected {
                let fill = pixel(background(kind: kind, dark: dark), 20, 10)
                check(
                    abs(fill.alphaComponent - alpha) < 0.02
                        && (dark ? fill.redComponent > 0.9 : fill.redComponent < 0.1),
                    "background \(kind) should be a neutral fill at \(alpha)")
            }
            check(
                pixel(background(kind: 7, dark: dark), 20, 10).alphaComponent == 0,
                "an unknown background draws nothing")
        }

        print("symbol images: drawn=\(drawn) failures=\(failures)")
        exit(failures == 0 && drawn > 0 ? 0 : 1)
    }
}
