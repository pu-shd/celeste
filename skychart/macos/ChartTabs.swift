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
    /// The order chart windows were opened in, for Window > Arrange Tabs By.
    fileprivate static let openingOrder = NSMapTable<NSWindow, NSNumber>.weakToStrongObjects()
    private static var opened = 0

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
        if openingOrder.object(forKey: window) == nil {
            opened += 1
            openingOrder.setObject(NSNumber(value: opened), forKey: window)
        }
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

/// Celeste's Window menu on macOS, laid out as Safari's.
///
/// Celeste adds Minimize, Zoom, the tab commands (Show Previous Tab, Show Next Tab, Move
/// Tab to New Window, Merge All Windows), Arrange Tabs By and Bring All to Front, and makes
/// the menu the application's Window menu. AppKit then adds the rest when the menu opens:
/// Fill, Center, Move & Resize, Full Screen Tile and moving to another display, and the
/// list of windows. Celeste's own items (Sync chart, Track, Lock chart) stay in between.
@objc(CDCWindowMenu)
public final class WindowMenu: NSObject, NSMenuItemValidation {
    private static let shared = WindowMenu()
    private static let marker = "io.github.pu-shd.celeste.window-menu"

    private weak var menu: NSMenu?
    private var arrangeItem: NSMenuItem?
    private var observer: NSObjectProtocol?
    private var tidying = false

    /// Adds Celeste's items to `menu` once and makes it the Window menu. Lazarus may set the
    /// main menu again, so calling it again only makes sure `menu` is the Window menu.
    @objc(installInMenu:)
    public static func install(in menu: NSMenu) {
        shared.install(menu)
    }

    /// Orders the tabs of `window`'s tab group by name; the selected tab stays selected.
    @objc(arrangeTabsByNameOfWindow:)
    public static func arrangeTabsByName(of window: NSWindow) {
        arrange(window) { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    /// Orders the tabs of `window`'s tab group in the order their charts were opened.
    @objc(arrangeTabsByOpeningOrderOfWindow:)
    public static func arrangeTabsByOpeningOrder(of window: NSWindow) {
        func opened(_ window: NSWindow) -> Int {
            ChartTabs.openingOrder.object(forKey: window)?.intValue ?? Int.max
        }
        arrange(window) { opened($0) < opened($1) }
    }

    private static func arrange(_ window: NSWindow, by inOrder: (NSWindow, NSWindow) -> Bool) {
        guard let group = window.tabGroup, group.windows.count > 1 else { return }
        let selected = group.selectedWindow
        // A stable sort, so tabs that compare equal keep their order.
        let sorted = group.windows.enumerated().sorted { a, b in
            inOrder(a.element, b.element) || (!inOrder(b.element, a.element) && a.offset < b.offset)
        }.map { $0.element }
        for (index, tab) in sorted.enumerated() where group.windows[index] !== tab {
            group.insertWindow(tab, at: index)
        }
        // Inserting a tab selects it.
        if let selected = selected, group.selectedWindow !== selected {
            group.selectedWindow = selected
        }
    }

    private func install(_ menu: NSMenu) {
        // The full-screen command stays in the View menu, as in Safari.
        UserDefaults.standard.register(defaults: ["NSFullScreenMenuItemEverywhere": false])
        if self.menu !== menu || !menu.items.contains(where: { isOurs($0) }) {
            add(to: menu)
        }
        // Making the same menu the Window menu again has AppKit add its window commands
        // (Fill, Center, Move & Resize, Full Screen Tile, Arrange in Front) once more the
        // next time it opens, and Celeste installs the menu on every tab switch.
        if NSApp.windowsMenu !== menu {
            NSApp.windowsMenu = menu
        }
        tidy()
    }

    private func add(to menu: NSMenu) {
        if let observer = observer {
            NotificationCenter.default.removeObserver(observer)
        }
        self.menu = menu
        let minimize = item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m")
        minimize.target = nil
        let zoom = item("Zoom", #selector(NSWindow.performZoom(_:)))
        zoom.target = nil
        menu.insertItem(minimize, at: 0)
        menu.insertItem(zoom, at: 1)
        menu.insertItem(separator(), at: 2)

        // AppKit adds the tab commands itself only while automatic window tabbing is
        // on; with them here it adds none. Each acts on the key window.
        menu.addItem(separator())
        for (title, action, key, modifiers) in [
            (
                "Show Previous Tab", #selector(NSWindow.selectPreviousTab(_:)), "\t",
                NSEvent.ModifierFlags([.control, .shift])
            ),
            (
                "Show Next Tab", #selector(NSWindow.selectNextTab(_:)), "\t",
                NSEvent.ModifierFlags.control
            ),
            ("Move Tab to New Window", #selector(NSWindow.moveTabToNewWindow(_:)), "", []),
            ("Merge All Windows", #selector(NSWindow.mergeAllWindows(_:)), "", []),
        ] as [(String, Selector, String, NSEvent.ModifierFlags)] {
            let command = item(title, action, key)
            command.keyEquivalentModifierMask = modifiers
            command.target = nil
            menu.addItem(command)
        }

        let arrange = item("Arrange Tabs By", nil)
        let choices = NSMenu(title: arrange.title)
        choices.addItem(item("Name", #selector(arrangeTabsByName(_:))))
        choices.addItem(item("Opening Order", #selector(arrangeTabsByOpeningOrder(_:))))
        arrange.submenu = choices
        menu.addItem(arrange)
        arrangeItem = arrange
        let front = item("Bring All to Front", #selector(NSApplication.arrangeInFront(_:)))
        front.target = nil
        menu.addItem(separator())
        menu.addItem(front)

        // AppKit adds its items while the menu opens; keep Arrange Tabs By after Merge
        // All Windows and one separator between groups.
        observer = NotificationCenter.default.addObserver(
            forName: NSMenu.didAddItemNotification, object: menu, queue: nil
        ) { [weak self] _ in
            self?.tidy()
        }
    }

    private func item(_ title: String, _ action: Selector?, _ key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        item.identifier = NSUserInterfaceItemIdentifier(Self.marker)
        return item
    }

    private func separator() -> NSMenuItem {
        let item = NSMenuItem.separator()
        item.identifier = NSUserInterfaceItemIdentifier(Self.marker)
        return item
    }

    private func isOurs(_ item: NSMenuItem) -> Bool {
        item.identifier?.rawValue == Self.marker
    }

    private func tidy() {
        guard !tidying, let menu = menu else { return }
        tidying = true
        defer { tidying = false }
        if let arrange = arrangeItem,
            let merge = menu.items.first(where: {
                $0.action == #selector(NSWindow.mergeAllWindows(_:))
            }),
            menu.index(of: arrange) != menu.index(of: merge) + 1
        {
            menu.removeItem(arrange)
            menu.insertItem(arrange, at: menu.index(of: merge) + 1)
        }
        // Hidden items (Lazarus hides the floating-chart arrangements) can leave two
        // separators together.
        var afterSeparator = true
        for item in menu.items {
            if item.isSeparatorItem {
                item.isHidden = afterSeparator
                afterSeparator = true
            } else if !item.isHidden {
                afterSeparator = false
            }
        }
    }

    private static var keyChartWindow: NSWindow? {
        let window = NSApp.keyWindow ?? NSApp.mainWindow
        return window.flatMap { ChartTabs.isChartWindow($0) ? $0 : nil }
    }

    @objc private func arrangeTabsByName(_ sender: Any?) {
        if let window = Self.keyChartWindow { Self.arrangeTabsByName(of: window) }
    }

    @objc private func arrangeTabsByOpeningOrder(_ sender: Any?) {
        if let window = Self.keyChartWindow { Self.arrangeTabsByOpeningOrder(of: window) }
    }

    public func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(arrangeTabsByName(_:))
            || menuItem.action == #selector(arrangeTabsByOpeningOrder(_:))
        {
            return (Self.keyChartWindow?.tabbedWindows?.count ?? 1) > 1
        }
        return true
    }
}
