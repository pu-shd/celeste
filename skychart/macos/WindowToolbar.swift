// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit

/// What a chart window's native toolbar asks Celeste. Pascal implements it.
@objc(CDCWindowToolbarActions)
protocol WindowToolbarActions: NSObjectProtocol {
    /// Run the action, as a click on its Lazarus toolbar button does. `modifiers` are
    /// the raw `NSEvent.ModifierFlags` held during the click.
    func perform(_ name: String, modifiers: Int)
    /// Show the action's toolbar menu (Toolbar Editor and its Setup page) at the
    /// pointer, as a right-click on its Lazarus button does.
    func showMenu(_ name: String)
    /// The action's state: `WindowToolbar.enabledState` and `WindowToolbar.onState`
    /// bits.
    func state(_ name: String) -> Int
}

/// The main bar as a native toolbar in every chart window.
///
/// Celeste lays out the main bar as before, in its hidden Lazarus toolbar, and
/// sends the result here item by item. Every chart window gets its own `NSToolbar`
/// with the same items: an action button, a space for a divider, or a view of the
/// SwiftUI search box, time step or time unit. Customizing is off; the Toolbar
/// Editor still chooses the items.
@MainActor
@objc(CDCWindowToolbar)
final class WindowToolbar: NSObject, NSToolbarDelegate {
    @objc static let enabledState = 1
    @objc static let onState = 2
    /// Height of the icons, in points.
    static let iconPoints: CGFloat = 15

    enum Kind: Int {
        case action = 0
        case space = 1
        case search = 2
        case timeStep = 3
        case timeUnit = 4
    }

    struct Item: Equatable {
        let kind: Kind
        let name: String
        let label: String
        let help: String
        let icon: Int
        let png: Data?
        let width: CGFloat

        var identifier: NSToolbarItem.Identifier {
            switch kind {
            case .action: return NSToolbarItem.Identifier("action." + name)
            case .space: return .space
            case .search: return NSToolbarItem.Identifier("control.search")
            case .timeStep: return NSToolbarItem.Identifier("control.timeStep")
            case .timeUnit: return NSToolbarItem.Identifier("control.timeUnit")
            }
        }
    }

    private let actions: WindowToolbarActions
    private let controls: ToolbarModel?
    private var items: [Item] = []
    private var pending: [Item] = []
    /// Toolbars with one identifier copy each other's items, so each set of items
    /// gets a new identifier.
    private var generation = 0
    private var toolbars: [(window: NSWindow, toolbar: NSToolbar)] = []
    private var shown = true
    private var showsLabels = false

    init(actions: WindowToolbarActions, controls: ToolbarModel?) {
        self.actions = actions
        self.controls = controls
        super.init()
    }

    @objc static func make(actions: WindowToolbarActions, controls: ToolbarModel?)
        -> WindowToolbar
    {
        WindowToolbar(actions: actions, controls: controls)
    }

    // MARK: Items, sent by Pascal in order

    @objc func beginItems() { pending = [] }

    @objc func addAction(_ name: String, label: String, help: String, icon: Int, png: Data?) {
        // A toolbar shows each action once.
        guard !pending.contains(where: { $0.kind == .action && $0.name == name }) else { return }
        pending.append(
            Item(
                kind: .action, name: name, label: label, help: help, icon: icon,
                png: png?.isEmpty == false ? png : nil, width: 0))
    }

    @objc func addSpace() {
        // No space first, last or twice in a row.
        guard let last = pending.last, last.kind != .space else { return }
        pending.append(
            Item(kind: .space, name: "", label: "", help: "", icon: -1, png: nil, width: 0))
    }

    @objc func addControl(_ kind: Int, label: String, help: String, width: Double) {
        guard let kind = Kind(rawValue: kind), kind.rawValue >= Kind.search.rawValue,
            controls != nil, !pending.contains(where: { $0.kind == kind })
        else { return }
        pending.append(
            Item(
                kind: kind, name: "", label: label, help: help, icon: -1, png: nil,
                width: CGFloat(width)))
    }

    /// Use the items sent since `beginItems`; rebuilds every toolbar if they changed.
    @objc func commitItems() {
        if pending.last?.kind == .space { pending.removeLast() }
        guard pending != items else { return }
        items = pending
        generation += 1
        let windows = toolbars.map(\.window)
        detachAll()
        windows.forEach(attach)
    }

    // MARK: Windows

    /// Give `window` the toolbar, once.
    @objc func attach(_ window: NSWindow) {
        prune()
        guard !toolbars.contains(where: { $0.window === window }) else { return }
        let toolbar = NSToolbar(identifier: "CelesteMainBar.\(generation)")
        toolbar.delegate = self
        toolbar.allowsUserCustomization = false
        toolbar.autosavesConfiguration = false
        toolbar.displayMode = showsLabels ? .iconAndLabel : .iconOnly
        toolbar.isVisible = shown
        if #available(macOS 11, *) { window.toolbarStyle = .unified }
        window.toolbar = toolbar
        toolbars.append((window, toolbar))
    }

    @objc func detach(_ window: NSWindow) {
        guard let index = toolbars.firstIndex(where: { $0.window === window }) else { return }
        let entry = toolbars.remove(at: index)
        entry.toolbar.delegate = nil
        if entry.window.toolbar === entry.toolbar { entry.window.toolbar = nil }
    }

    @objc func detachAll() {
        toolbars.map(\.window).forEach(detach)
    }

    @objc func setShown(_ value: Bool) {
        shown = value
        for entry in toolbars where entry.toolbar.isVisible != value {
            entry.toolbar.isVisible = value
        }
    }

    @objc func setShowsLabels(_ value: Bool) {
        showsLabels = value
        let mode: NSToolbar.DisplayMode = value ? .iconAndLabel : .iconOnly
        for entry in toolbars where entry.toolbar.displayMode != mode {
            entry.toolbar.displayMode = mode
        }
    }

    /// Windows that are gone keep no toolbar here.
    private func prune() {
        toolbars.removeAll { $0.window.toolbar !== $0.toolbar }
    }

    // MARK: For tests

    @objc func itemNames(in window: NSWindow) -> [String] {
        guard let toolbar = window.toolbar, toolbars.contains(where: { $0.toolbar === toolbar })
        else { return [] }
        return toolbar.items.map { $0.itemIdentifier.rawValue }
    }

    /// Click the action's button in `window`'s toolbar; false if it has none.
    @objc func click(_ name: String, in window: NSWindow) -> Bool {
        guard let item = actionItem(name, in: window), item.button.isEnabled else { return false }
        item.button.performClick(nil)
        return true
    }

    @objc func rightClick(_ name: String, in window: NSWindow) -> Bool {
        guard let item = actionItem(name, in: window) else { return false }
        item.showMenu()
        return true
    }

    /// The button's state after validation: the `enabledState` and `onState` bits,
    /// or -1 without the button.
    @objc func shownState(_ name: String, in window: NSWindow) -> Int {
        guard let item = actionItem(name, in: window) else { return -1 }
        item.validate()
        return (item.button.isEnabled ? Self.enabledState : 0)
            | (item.button.state == .on ? Self.onState : 0)
    }

    @objc func isShown(in window: NSWindow) -> Bool { window.toolbar?.isVisible ?? false }

    @objc func showsLabels(in window: NSWindow) -> Bool {
        window.toolbar?.displayMode == .iconAndLabel
    }

    private func actionItem(_ name: String, in window: NSWindow) -> ActionItem? {
        window.toolbar?.items.lazy.compactMap { $0 as? ActionItem }.first { $0.name == name }
    }

    // MARK: NSToolbarDelegate

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        items.map(\.identifier)
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        items.map(\.identifier)
    }

    func toolbar(
        _ toolbar: NSToolbar, itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> NSToolbarItem? {
        guard let item = items.first(where: { $0.identifier == itemIdentifier }) else {
            return nil
        }
        switch item.kind {
        case .action:
            return ActionItem(item, actions: actions)
        case .space:
            return nil
        case .search, .timeStep, .timeUnit:
            guard let controls = controls else { return nil }
            let view: NSView
            switch item.kind {
            case .search: view = controls.makeSearchView()
            case .timeStep: view = controls.makeTimeStepView()
            default: view = controls.makeTimeUnitView()
            }
            view.widthAnchor.constraint(equalToConstant: item.width).isActive = true
            let toolbarItem = NSToolbarItem(itemIdentifier: itemIdentifier)
            toolbarItem.view = view
            toolbarItem.label = item.label
            toolbarItem.paletteLabel = item.label
            toolbarItem.toolTip = item.help
            return toolbarItem
        }
    }
}

/// A toolbar button for one Celeste action. Its state comes from the action each
/// time AppKit validates the toolbar, so it follows menu commands and key
/// shortcuts too.
@MainActor
final class ActionItem: NSToolbarItem {
    let name: String
    let button = ActionButton()
    private let actions: WindowToolbarActions

    init(_ item: WindowToolbar.Item, actions: WindowToolbarActions) {
        name = item.name
        self.actions = actions
        super.init(itemIdentifier: item.identifier)
        label = item.label
        paletteLabel = item.label
        toolTip = item.help
        let image =
            SymbolImages.toolbarImage(index: item.icon, points: WindowToolbar.iconPoints)
            ?? item.png.flatMap { data in
                NSImage(data: data).map { image in
                    let side = WindowToolbar.iconPoints * 1.25
                    image.size = NSSize(width: side, height: side)
                    return image
                }
            }
        button.image = image
        button.imagePosition = image == nil ? .noImage : .imageOnly
        if image == nil { button.title = item.label }
        button.bezelStyle = .texturedRounded
        button.setButtonType(.pushOnPushOff)
        button.toolTip = item.help
        button.setAccessibilityLabel(item.label)
        button.target = self
        button.action = #selector(clicked(_:))
        button.onRightClick = { [weak self] in self?.showMenu() }
        view = button
        let menuItem = NSMenuItem(
            title: item.label, action: #selector(clicked(_:)), keyEquivalent: "")
        menuItem.target = self
        menuItem.image = image
        menuFormRepresentation = menuItem
    }

    @objc func clicked(_ sender: Any?) {
        let flags = NSApp.currentEvent?.modifierFlags ?? []
        actions.perform(
            name, modifiers: Int(flags.intersection(.deviceIndependentFlagsMask).rawValue))
        validate()
    }

    func showMenu() { actions.showMenu(name) }

    override func validate() {
        let state = actions.state(name)
        let enabled = state & WindowToolbar.enabledState != 0
        let on = state & WindowToolbar.onState != 0
        isEnabled = enabled
        button.isEnabled = enabled
        button.state = on ? .on : .off
        button.contentTintColor = on ? .controlAccentColor : nil
        menuFormRepresentation?.state = on ? .on : .off
    }
}

/// A toolbar button that reports right-clicks, which open Celeste's toolbar menu.
final class ActionButton: NSButton {
    var onRightClick: (() -> Void)?

    override func rightMouseDown(with event: NSEvent) {
        if let onRightClick = onRightClick {
            onRightClick()
        } else {
            super.rightMouseDown(with: event)
        }
    }
}
