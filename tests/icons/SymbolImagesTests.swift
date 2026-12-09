// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
//
// Native test for skychart/macos/Symbols.swift. Build it together with Symbols.swift
// and SymbolMap.swift; see scripts/about-credit.sh.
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
        check(
            SymbolImages.pngData(index: 61, pixels: 16, light: false) == nil,
            "custom icon 61 has no symbol")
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

        print("symbol images: drawn=\(drawn) failures=\(failures)")
        exit(failures == 0 && drawn > 0 ? 0 : 1)
    }
}
