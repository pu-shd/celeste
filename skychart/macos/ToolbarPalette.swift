// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit

/// Customize Toolbar's sheet cannot grow taller than its window below the
/// toolbar, and Celeste offers over a hundred items. AppKit then squeezes the
/// row with the Done button to no height, so a click on Done misses it. This
/// puts the sheet's item palette in a scroll view, which gives way first, so the
/// Done row keeps its height. When the sheet's views are not laid out as
/// expected, it leaves them alone.
@MainActor
enum ToolbarPalette {
    /// The scroll view's clip view starts at the top of the palette.
    final class TopClipView: NSClipView {
        override var isFlipped: Bool { true }
    }

    /// Fit the item palette of `sheet`, a Customize Toolbar sheet. Returns true
    /// when the palette now scrolls.
    @discardableResult
    static func fit(_ sheet: NSWindow) -> Bool {
        guard let content = sheet.contentView,
            let done = buttons(in: content).first(where: {
                $0.action == NSSelectorFromString("ok:") || $0.keyEquivalent == "\r"
            }),
            let row = done.superview as? NSStackView,
            let outer = row.superview as? NSStackView,
            outer.orientation == .vertical,
            let palette = outer.arrangedSubviews.first,
            palette !== row, !(palette is NSScrollView),
            outer.arrangedSubviews.contains(row)
        else { return false }

        outer.removeArrangedSubview(palette)
        palette.removeFromSuperview()
        let scroll = NSScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.drawsBackground = false
        scroll.borderType = .noBorder
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.contentView = TopClipView()
        scroll.contentView.drawsBackground = false
        palette.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = palette
        outer.insertArrangedSubview(scroll, at: 0)

        let clip = scroll.contentView
        // As tall as the palette when there is room, and shorter when there is not.
        let tall = scroll.heightAnchor.constraint(equalTo: palette.heightAnchor)
        tall.priority = .defaultLow
        NSLayoutConstraint.activate([
            palette.leadingAnchor.constraint(equalTo: clip.leadingAnchor),
            palette.trailingAnchor.constraint(equalTo: clip.trailingAnchor),
            palette.topAnchor.constraint(equalTo: clip.topAnchor),
            scroll.widthAnchor.constraint(equalTo: outer.widthAnchor),
            scroll.heightAnchor.constraint(lessThanOrEqualTo: palette.heightAnchor),
            tall,
        ])
        scroll.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        scroll.setContentHuggingPriority(.defaultLow, for: .vertical)
        row.setContentCompressionResistancePriority(.required, for: .vertical)
        for view in row.arrangedSubviews {
            view.setContentCompressionResistancePriority(.required, for: .vertical)
        }
        // The palette's contents decide its height, now that the sheet no
        // longer does; its heading stays in view at the top.
        for inner in palette.subviews {
            NSLayoutConstraint.activate([
                inner.topAnchor.constraint(greaterThanOrEqualTo: palette.topAnchor),
                inner.bottomAnchor.constraint(lessThanOrEqualTo: palette.bottomAnchor),
            ])
        }
        outer.setVisibilityPriority(.mustHold, for: row)
        outer.layoutSubtreeIfNeeded()
        clip.scroll(to: .zero)
        scroll.reflectScrolledClipView(clip)
        return true
    }

    static func buttons(in view: NSView) -> [NSButton] {
        view.subviews.flatMap { sub -> [NSButton] in
            (sub as? NSButton).map { [$0] + buttons(in: sub) } ?? buttons(in: sub)
        }
    }
}
