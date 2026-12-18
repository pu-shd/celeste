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
    /// The user customized the toolbar: its items, by their Celeste toolbar names,
    /// with `Divider` for a space. Celeste saves them as the main bar.
    func customized(_ names: [String])
}

/// The main bar as a native toolbar in every chart window.
///
/// Celeste lays out the main bar as before, in its hidden Lazarus toolbar, and
/// sends the result here item by item. Every chart window gets its own `NSToolbar`
/// with the same items: an action button, a space for a divider, a group of buttons
/// for a panel of clickable images, or a view of the SwiftUI search box, time step
/// or time unit.
///
/// Customize Toolbar offers every item of the catalog Pascal sends, with Celeste's
/// default main bar as the default set. When the user changes a toolbar, here or by
/// Command-dragging, the new items go back to Pascal by name, and Celeste lays out
/// and saves the main bar from them as if the Toolbar Editor had.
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
        case group = 5
    }

    /// The name Celeste's toolbar settings use for a space.
    nonisolated static let spaceName = "Divider"

    /// One toolbar item. `name` is the item's name in Celeste's toolbar settings:
    /// the action, control or panel name.
    struct Item: Equatable {
        let kind: Kind
        let name: String
        let label: String
        let help: String
        let icon: Int
        let png: Data?
        let width: CGFloat
        /// The buttons of a group.
        var children: [Item] = []

        var identifier: NSToolbarItem.Identifier {
            switch kind {
            case .action: return NSToolbarItem.Identifier("action." + name)
            case .space: return .space
            case .search: return NSToolbarItem.Identifier("control.search")
            case .timeStep: return NSToolbarItem.Identifier("control.timeStep")
            case .timeUnit: return NSToolbarItem.Identifier("control.timeUnit")
            case .group: return NSToolbarItem.Identifier("group." + name)
            }
        }

        var settingsName: String { kind == .space ? WindowToolbar.spaceName : name }

        /// Widths and icon data follow the layout, so they do not make items differ.
        static func == (a: Item, b: Item) -> Bool {
            a.kind == b.kind && a.name == b.name && a.label == b.label && a.help == b.help
                && a.icon == b.icon && a.children == b.children
        }

        static let space = Item(
            kind: .space, name: "", label: "", help: "", icon: -1, png: nil, width: 0)
    }

    /// Where `add…` calls go.
    private enum Target { case items, catalog }

    private let actions: WindowToolbarActions
    private let controls: ToolbarModel?
    private var items: [Item] = []
    private var pending: [Item] = []
    private var target = Target.items
    /// Every item Customize Toolbar offers, by identifier, in Pascal's order.
    private var catalog: [Item] = []
    private var defaultNames: [String] = []
    /// A layout check is queued for the next turn of the run loop.
    private var checkQueued = false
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
        // Customize Toolbar opens from the View menu or the toolbar's own menu.
        NotificationCenter.default.addObserver(
            self, selector: #selector(sheetWillBegin(_:)),
            name: NSWindow.willBeginSheetNotification, object: nil)
    }

    /// Keep Done reachable in Customize Toolbar (ToolbarPalette), once AppKit
    /// has attached and laid out the sheet.
    @objc private func sheetWillBegin(_ note: Notification) {
        guard let window = note.object as? NSWindow,
            toolbars.contains(where: { $0.window === window })
        else { return }
        DispatchQueue.main.async {
            guard let toolbar = window.toolbar, toolbar.customizationPaletteIsRunning,
                let sheet = window.attachedSheet
            else { return }
            ToolbarPalette.fit(sheet)
        }
    }

    @objc static func make(actions: WindowToolbarActions, controls: ToolbarModel?)
        -> WindowToolbar
    {
        WindowToolbar(actions: actions, controls: controls)
    }

    // MARK: Items, sent by Pascal in order

    @objc func beginItems() {
        pending = []
        target = .items
    }

    /// The items Customize Toolbar offers come next, in the same calls as the
    /// toolbar's items, until `commitCatalog`.
    @objc func beginCatalog() {
        pending = []
        target = .catalog
    }

    @objc func addAction(_ name: String, label: String, help: String, icon: Int, png: Data?) {
        // A toolbar shows each action once.
        guard !contains(.action, name) else { return }
        pending.append(action(name, label: label, help: help, icon: icon, png: png))
    }

    /// A button of the group `group`: consecutive buttons of one group share an item.
    @objc func addGroupedAction(
        _ name: String, label: String, help: String, icon: Int, png: Data?, group: String,
        groupLabel: String
    ) {
        let button = action(name, label: label, help: help, icon: icon, png: png)
        if let last = pending.last, last.kind == .group, last.name == group {
            guard !last.children.contains(where: { $0.name == name }) else { return }
            pending[pending.count - 1].children.append(button)
            return
        }
        guard !contains(.group, group) else { return }
        pending.append(
            Item(
                kind: .group, name: group, label: groupLabel, help: groupLabel, icon: -1,
                png: nil, width: 0, children: [button]))
    }

    @objc func addSpace() {
        // No space first, last or twice in a row.
        guard target == .items, let last = pending.last, last.kind != .space else { return }
        pending.append(.space)
    }

    @objc func addControl(
        _ kind: Int, name: String, label: String, help: String, width: Double
    ) {
        guard let kind = Kind(rawValue: kind), [.search, .timeStep, .timeUnit].contains(kind),
            controls != nil, !pending.contains(where: { $0.kind == kind })
        else { return }
        pending.append(
            Item(
                kind: kind, name: name, label: label, help: help, icon: -1, png: nil,
                width: CGFloat(width)))
    }

    /// Use the items sent since `beginItems`; rebuilds every toolbar if they changed.
    @objc func commitItems() {
        guard target == .items else { return }
        if pending.last?.kind == .space { pending.removeLast() }
        guard pending != items else { return }
        items = pending
        generation += 1
        let windows = toolbars.map(\.window)
        detachAll()
        windows.forEach(attach)
    }

    /// Use the items sent since `beginCatalog` as the ones Customize Toolbar offers.
    @objc func commitCatalog() {
        guard target == .catalog else { return }
        catalog = pending
        pending = []
        target = .items
        let customizable = !catalog.isEmpty
        for entry in toolbars { entry.toolbar.allowsUserCustomization = customizable }
    }

    /// The default set of Customize Toolbar, by Celeste toolbar names.
    @objc func setDefaultNames(_ names: [String]) { defaultNames = names }

    private func contains(_ kind: Kind, _ name: String) -> Bool {
        pending.contains { $0.kind == kind && $0.name == name }
    }

    private func action(_ name: String, label: String, help: String, icon: Int, png: Data?)
        -> Item
    {
        Item(
            kind: .action, name: name, label: label, help: help, icon: icon,
            png: png?.isEmpty == false ? png : nil, width: 0)
    }

    /// The item with Celeste toolbar name `name`, from the toolbar or the catalog.
    private func item(named name: String) -> Item? {
        if name == Self.spaceName { return .space }
        return (items + catalog).first { $0.kind != .space && $0.name == name }
    }

    private func item(for identifier: NSToolbarItem.Identifier) -> Item? {
        if identifier == .space { return .space }
        return (items + catalog).first { $0.identifier == identifier }
    }

    // MARK: Customizing

    /// Open Customize Toolbar for the key chart window, or the first one.
    @objc func customize() {
        prune()
        let entry =
            toolbars.first { $0.window.isKeyWindow } ?? toolbars.first { $0.window.isVisible }
        guard let toolbar = entry?.toolbar, toolbar.allowsUserCustomization else { return }
        toolbar.runCustomizationPalette(nil)
    }

    @objc var canCustomize: Bool { !catalog.isEmpty && !toolbars.isEmpty && shown }

    /// Look at the toolbars on the next turn of the run loop, once AppKit has
    /// finished changing them.
    func queueLayoutCheck() {
        guard !checkQueued else { return }
        checkQueued = true
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.checkQueued = false
            self.checkLayout()
        }
    }

    /// If the user changed a toolbar, adopt its items and tell Celeste. Toolbars
    /// with one identifier copy each other's changes, so the others follow.
    func checkLayout() {
        prune()
        // Only a toolbar the user can see changes; one still loading has no items.
        for entry in toolbars
        where entry.window.isVisible && !entry.toolbar.customizationPaletteIsRunning {
            let identifiers = entry.toolbar.items.map(\.itemIdentifier)
            guard !identifiers.isEmpty, identifiers != items.map(\.identifier) else { continue }
            let changed = identifiers.compactMap(item(for:))
            guard changed.count == identifiers.count else { continue }
            items = changed
            actions.customized(changed.map(\.settingsName))
            return
        }
    }

    @objc private func sheetEnded(_ notification: Notification) { queueLayoutCheck() }

    // MARK: Windows

    /// Give `window` the toolbar, once.
    @objc func attach(_ window: NSWindow) {
        prune()
        guard !toolbars.contains(where: { $0.window === window }) else { return }
        let toolbar = NSToolbar(identifier: "CelesteMainBar.\(generation)")
        toolbar.delegate = self
        toolbar.allowsUserCustomization = !catalog.isEmpty
        // Celeste saves the items as its main bar, not in the app's defaults.
        toolbar.autosavesConfiguration = false
        // Labels follow the Toolbar Editor's Show captions.
        if #available(macOS 15, *) { toolbar.allowsDisplayModeCustomization = false }
        toolbar.displayMode = showsLabels ? .iconAndLabel : .iconOnly
        toolbar.isVisible = shown
        if #available(macOS 11, *) { window.toolbarStyle = .unified }
        window.toolbar = toolbar
        toolbars.append((window, toolbar))
        NotificationCenter.default.removeObserver(
            self, name: NSWindow.didEndSheetNotification, object: window)
        NotificationCenter.default.addObserver(
            self, selector: #selector(sheetEnded(_:)), name: NSWindow.didEndSheetNotification,
            object: window)
    }

    @objc func detach(_ window: NSWindow) {
        guard let index = toolbars.firstIndex(where: { $0.window === window }) else { return }
        let entry = toolbars.remove(at: index)
        NotificationCenter.default.removeObserver(
            self, name: NSWindow.didEndSheetNotification, object: entry.window)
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
        if let group = groupItem(name, in: window) { return group.click(name) }
        guard let item = actionItem(name, in: window), item.button.isEnabled else { return false }
        item.button.performClick(nil)
        return true
    }

    /// The identifiers Customize Toolbar offers and its default set.
    @objc func allowedNames(in window: NSWindow) -> [String] {
        guard let toolbar = window.toolbar else { return [] }
        return toolbarAllowedItemIdentifiers(toolbar).map(\.rawValue)
    }

    @objc func defaultSetNames() -> [String] { defaultSet.map(\.rawValue) }

    @objc func isCustomizable(in window: NSWindow) -> Bool {
        window.toolbar?.allowsUserCustomization ?? false
    }

    /// Change `window`'s toolbar as Customize Toolbar does, then report the change
    /// as after the sheet closes.
    @objc func insert(_ identifier: String, at index: Int, in window: NSWindow) {
        window.toolbar?.insertItem(
            withItemIdentifier: NSToolbarItem.Identifier(identifier), at: index)
        checkLayout()
    }

    @objc func remove(at index: Int, in window: NSWindow) {
        window.toolbar?.removeItem(at: index)
        checkLayout()
    }

    @objc func rightClick(_ name: String, in window: NSWindow) -> Bool {
        guard let item = actionItem(name, in: window) else { return false }
        item.showMenu()
        return true
    }

    /// The button's state after validation: the `enabledState` and `onState` bits,
    /// or -1 without the button.
    @objc func shownState(_ name: String, in window: NSWindow) -> Int {
        if let group = groupItem(name, in: window) { return group.shownState(name) }
        guard let item = actionItem(name, in: window) else { return -1 }
        item.validate()
        return (item.button.isEnabled ? Self.enabledState : 0)
            | (item.button.state == .on ? Self.onState : 0)
    }

    @objc func isShown(in window: NSWindow) -> Bool { window.toolbar?.isVisible ?? false }

    /// Put the cursor in `window`'s search field, its text selected, as
    /// Command-F does; false when the window's toolbar shows no search field.
    @objc(focusSearchIn:)
    func focusSearch(in window: NSWindow) -> Bool {
        guard let toolbar = window.toolbar, toolbar.isVisible,
            let item = toolbar.items.first(where: {
                $0.itemIdentifier == NSToolbarItem.Identifier("control.search")
            }),
            let field = Self.textField(in: item.view), field.window === window
        else { return false }
        return window.makeFirstResponder(field)
    }

    /// The search box's text field, the first editable one in `view`.
    private static func textField(in view: NSView?) -> NSTextField? {
        guard let view = view else { return nil }
        if let field = view as? NSTextField, field.isEditable { return field }
        for child in view.subviews {
            if let field = textField(in: child) { return field }
        }
        return nil
    }

    @objc func showsLabels(in window: NSWindow) -> Bool {
        window.toolbar?.displayMode == .iconAndLabel
    }

    private func actionItem(_ name: String, in window: NSWindow) -> ActionItem? {
        window.toolbar?.items.lazy.compactMap { $0 as? ActionItem }.first { $0.name == name }
    }

    private func groupItem(_ name: String, in window: NSWindow) -> GroupItem? {
        window.toolbar?.items.lazy.compactMap { $0 as? GroupItem }.first {
            $0.names.contains(name)
        }
    }

    // MARK: NSToolbarDelegate

    /// The toolbar's items when it is made; Customize Toolbar's default set is
    /// Celeste's default main bar.
    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        if toolbar.customizationPaletteIsRunning, !defaultSet.isEmpty { return defaultSet }
        return items.map(\.identifier)
    }

    private var defaultSet: [NSToolbarItem.Identifier] {
        defaultNames.compactMap { item(named: $0)?.identifier }
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        var seen = Set<NSToolbarItem.Identifier>()
        var allowed = (catalog + items).map(\.identifier).filter { seen.insert($0).inserted }
        if !allowed.contains(.space) { allowed.append(.space) }
        return allowed
    }

    func toolbarWillAddItem(_ notification: Notification) { queueLayoutCheck() }

    func toolbarDidRemoveItem(_ notification: Notification) { queueLayoutCheck() }

    func toolbar(
        _ toolbar: NSToolbar, itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> NSToolbarItem? {
        guard let item = item(for: itemIdentifier) else { return nil }
        switch item.kind {
        case .action:
            return ActionItem(item, actions: actions, owner: self)
        case .group:
            return GroupItem(item, actions: actions)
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
    private weak var owner: WindowToolbar?

    init(_ item: WindowToolbar.Item, actions: WindowToolbarActions, owner: WindowToolbar?) {
        name = item.name
        self.actions = actions
        self.owner = owner
        super.init(itemIdentifier: item.identifier)
        label = item.label
        paletteLabel = item.label
        toolTip = item.help
        let image = WindowToolbar.image(for: item)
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
        // Command-dragging moves items without telling the delegate; AppKit
        // validates the toolbar after every event, so look then.
        owner?.queueLayoutCheck()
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

extension WindowToolbar {
    /// The item's SF Symbol, or its Lazarus icon.
    static func image(for item: Item) -> NSImage? {
        SymbolImages.toolbarImage(index: item.icon, points: iconPoints)
            ?? item.png.flatMap { data in
                NSImage(data: data).map { image in
                    let side = iconPoints * 1.25
                    image.size = NSSize(width: side, height: side)
                    return image
                }
            }
    }
}

/// The buttons of a panel of clickable images, such as the magnitude panel, as one
/// segmented toolbar item. Each segment runs its image's click handler.
@MainActor
final class GroupItem: NSToolbarItem {
    let names: [String]
    let control = NSSegmentedControl()
    private let actions: WindowToolbarActions

    init(_ item: WindowToolbar.Item, actions: WindowToolbarActions) {
        names = item.children.map(\.name)
        self.actions = actions
        super.init(itemIdentifier: item.identifier)
        label = item.label
        paletteLabel = item.label
        toolTip = item.help
        control.segmentStyle = .texturedRounded
        control.trackingMode = .momentary
        control.segmentCount = item.children.count
        let menu = NSMenu(title: item.label)
        for (index, child) in item.children.enumerated() {
            let image = WindowToolbar.image(for: child)
            if let image = image {
                control.setImage(image, forSegment: index)
            } else {
                control.setLabel(child.label, forSegment: index)
            }
            control.setToolTip(child.help, forSegment: index)
            let menuItem = NSMenuItem(
                title: child.label, action: #selector(menuClicked(_:)), keyEquivalent: "")
            menuItem.target = self
            menuItem.tag = index
            menuItem.image = image
            menu.addItem(menuItem)
        }
        control.setAccessibilityLabel(item.label)
        control.target = self
        control.action = #selector(clicked(_:))
        view = control
        let menuItem = NSMenuItem(title: item.label, action: nil, keyEquivalent: "")
        menuItem.submenu = menu
        menuFormRepresentation = menuItem
    }

    @objc func clicked(_ sender: NSSegmentedControl) { run(sender.selectedSegment) }

    @objc func menuClicked(_ sender: NSMenuItem) { run(sender.tag) }

    private func run(_ index: Int) {
        guard names.indices.contains(index) else { return }
        actions.perform(names[index], modifiers: 0)
        validate()
    }

    /// Click the segment of `name`; false if it is disabled.
    func click(_ name: String) -> Bool {
        validate()
        guard let index = names.firstIndex(of: name), control.isEnabled(forSegment: index)
        else { return false }
        run(index)
        return true
    }

    func shownState(_ name: String) -> Int {
        validate()
        guard let index = names.firstIndex(of: name) else { return -1 }
        return control.isEnabled(forSegment: index) ? WindowToolbar.enabledState : 0
    }

    override func validate() {
        var any = false
        for (index, name) in names.enumerated() {
            let enabled = actions.state(name) & WindowToolbar.enabledState != 0
            control.setEnabled(enabled, forSegment: index)
            any = any || enabled
        }
        isEnabled = any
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
