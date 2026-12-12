// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors

import AppKit

/// Receives the system tab bar's requests for Celeste's chart windows.
@objc(CDCChartTabsActions)
public protocol ChartTabsActions: NSObjectProtocol {
    /// The tab bar's + button (or Window > New Tab) asks for a new chart.
    func newChartTab()
}

/// Puts each chart window in one macOS window tab group, so charts use the
/// system tab bar: a close button on each tab, the + button, Show Tab Bar,
/// Merge All Windows and dragging a tab out to its own window.
@objc(CDCChartTabs)
public final class ChartTabs: NSObject {
    /// Every chart window shares this identifier; other windows never tab with them.
    @objc public static let tabbingIdentifier = "io.github.pu-shd.celeste.chart"

    private static var actions: ChartTabsActions?

    @objc public static func setActions(_ newActions: ChartTabsActions?) {
        actions = newActions
    }

    /// Makes `window` a chart tab. With `existing`, the window joins the tab
    /// group that `existing` belongs to, as its last tab, where the tab bar's
    /// + button puts a new tab; otherwise it starts a group of its own.
    @objc(adoptWindow:beside:)
    public static func adopt(_ window: NSWindow, beside existing: NSWindow?) {
        window.tabbingMode = .preferred
        window.tabbingIdentifier = tabbingIdentifier
        installNewTabHandler(on: type(of: window))
        if let existing = existing, existing !== window,
            !(existing.tabbedWindows ?? []).contains(window)
        {
            let last = existing.tabbedWindows?.last ?? existing
            last.addTabbedWindow(window, ordered: .above)
        }
        window.makeKeyAndOrderFront(nil)
    }

    /// Shows `window`'s tab and makes it key.
    @objc(selectWindow:)
    public static func select(_ window: NSWindow) {
        if let group = window.tabGroup, group.selectedWindow !== window {
            group.selectedWindow = window
        }
        window.makeKeyAndOrderFront(nil)
    }

    /// Takes `window` out of its tab group and hides it, before Lazarus frees
    /// it. Lazarus clears a window's content view while it destroys the form;
    /// in a tab group that resizes the form's scroll view after its scroll
    /// bars are freed, which is an access violation.
    @objc(detachWindow:)
    public static func detach(_ window: NSWindow) {
        window.tabGroup?.removeWindow(window)
        window.tabbingMode = .disallowed
        window.orderOut(nil)
    }

    /// The number of tabs in `window`'s tab group (1 when it is alone).
    @objc(tabCountOfWindow:)
    public static func tabCount(of window: NSWindow) -> Int {
        window.tabbedWindows?.count ?? 1
    }

    /// Whether `window` is one of Celeste's chart tabs.
    @objc(isChartWindow:)
    public static func isChartWindow(_ window: NSWindow) -> Bool {
        window.tabbingIdentifier == tabbingIdentifier
    }

    /// AppKit shows the tab bar's + button, and enables Window > New Tab, when
    /// the window implements newWindowForTab:. NSResponder only declares it, and
    /// the Lazarus window class does not implement it, so it is added to that
    /// class at run time; only chart windows act on it.
    private static func installNewTabHandler(on windowClass: AnyClass) {
        let selector = #selector(NSResponder.newWindowForTab(_:))
        let handler: @convention(block) (NSWindow, Any?) -> Void = { window, _ in
            if ChartTabs.isChartWindow(window) {
                ChartTabs.actions?.newChartTab()
            }
        }
        // Does nothing when the class already has its own implementation.
        _ = class_addMethod(
            windowClass, selector, imp_implementationWithBlock(handler), "v@:@")
    }
}
