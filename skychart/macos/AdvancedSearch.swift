// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
//
// Edit > Advanced Search as a native floating Find panel. A pop-up menu picks
// the kind of object, and the panel shows only that kind's fields: a catalog
// number with a catalog pop-up, a filtered list of names, or an online name
// with its server and source. Find centers the chart on the object and Find
// Info shows its details; the panel stays open, and a miss is said in the
// panel instead of in an alert. Celeste supplies the kinds and lists and runs
// the search (cu_search_panel.pas).

import AppKit

/// What the panel searches, from Celeste.
@objc(CDCAdvancedSearchSource)
public protocol AdvancedSearchSource: NSObjectProtocol {
    /// The kinds' titles; a kind is its index here.
    @objc func searchKindTitles() -> [String]
    /// The kinds in the pop-up's order, with -1 for a separator.
    @objc func searchKindOrder() -> [NSNumber]
    /// The kind chosen last.
    @objc func currentSearchKind() -> Int
    /// How the kind is searched: see `AdvancedSearch.Style`.
    @objc(styleForKind:)
    func style(forKind kind: Int) -> Int
    /// The catalog prefixes the catalog pop-up offers for a catalog kind.
    @objc(catalogsForKind:)
    func catalogs(forKind kind: Int) -> [String]
    /// The names of a list kind. Celeste filters only the `filtered` style; the
    /// panel filters the others itself.
    @objc(namesForKind:filter:)
    func names(forKind kind: Int, filter: String) -> [String]
    /// The filter a `filtered` kind starts with.
    @objc(filterForKind:)
    func filter(forKind kind: Int) -> String
    @objc func onlineServers() -> [String]
    @objc func onlineSources() -> [String]
    @objc func onlineServer() -> Int
    @objc func onlineSource() -> Int
    /// Search for the object; `index` is its place in the names of a list
    /// kind, else -1. Returns why it was not found, or "" when it was.
    @objc(findKind:text:index:server:source:info:)
    func find(kind: Int, text: String, index: Int, server: Int, source: Int, info: Bool) -> String
}

/// The Advanced Search panel.
@objc(CDCAdvancedSearch)
public final class AdvancedSearch: NSWindowController, NSWindowDelegate, NSSearchFieldDelegate,
    NSTableViewDataSource, NSTableViewDelegate
{
    /// How a kind is searched.
    enum Style: Int {
        /// A catalog number typed in a field, with a catalog pop-up.
        case catalog = 0
        /// A name chosen in a list the panel filters.
        case list = 1
        /// A name chosen in a list Celeste filters (comets, asteroids).
        case filtered = 2
        /// A name looked up online.
        case online = 3
    }

    /// The panel shown, for tests.
    @objc public private(set) static weak var current: AdvancedSearch?

    @objc public let kindPopUp = NSPopUpButton()
    @objc public let catalogPopUp = NSPopUpButton(frame: .zero, pullsDown: true)
    @objc public let idField = NSTextField()
    @objc public let filterField = NSSearchField()
    @objc public let nameTable = NSTableView()
    @objc public let onlineField = NSTextField()
    @objc public let serverPopUp = NSPopUpButton()
    @objc public let sourceControl = NSSegmentedControl()
    @objc public let messageLabel = NSTextField(wrappingLabelWithString: "")
    @objc public let findButton = NSButton(title: "Find", target: nil, action: nil)
    /// Find, then show the object's details; available once an object is
    /// typed or chosen.
    @objc public let infoButton = NSButton(title: "Object Info", target: nil, action: nil)
    /// The kind shown.
    @objc public private(set) var kind = 0
    /// What the last search said; "" when the object was found.
    @objc public private(set) var message = ""
    /// How many searches ran, for tests.
    @objc public private(set) var searchCount = 0

    private let source: AdvancedSearchSource
    private let spinner = NSProgressIndicator()
    private let grid = NSGridView()
    private var catalogs: [String] = []
    /// The kind's names, and the places in them of the rows the list shows.
    private var names: [String] = []
    private var rows: [Int] = []

    private enum Row: Int {
        case kind = 0
        case catalog, filter, list, online, server, source, message
    }

    private init(source: AdvancedSearchSource) {
        self.source = source
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 200),
            styleMask: [.titled, .closable], backing: .buffered, defer: true)
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = true
        panel.becomesKeyOnlyIfNeeded = false
        panel.isReleasedWhenClosed = false
        super.init(window: panel)
        panel.delegate = self
        buildContent(in: panel)
        panel.center()
        panel.setFrameAutosaveName("CelesteAdvancedSearch")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { return nil }

    @objc public static func make(source: AdvancedSearchSource) -> AdvancedSearch {
        AdvancedSearch(source: source)
    }

    /// The panel's window.
    @objc public var panel: NSWindow? { window }

    @objc public var isShown: Bool { window?.isVisible ?? false }

    /// Bring the panel forward; when it was closed, start again from Celeste's
    /// kinds, lists and online settings.
    @objc(showWithTitle:)
    public func show(title: String) {
        guard let panel = window else { return }
        panel.title = title
        if !panel.isVisible {
            reload()
        }
        AdvancedSearch.current = self
        panel.makeKeyAndOrderFront(nil)
        focus()
    }

    @objc public func closePanel() {
        window?.close()
    }

    public func windowWillClose(_ notification: Notification) {
        if AdvancedSearch.current === self { AdvancedSearch.current = nil }
    }

    /// Escape closes the panel.
    override public func cancelOperation(_ sender: Any?) {
        closePanel()
    }

    // MARK: Building

    private func label(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.alignment = .right
        return label
    }

    private func buildContent(in panel: NSPanel) {
        kindPopUp.target = self
        kindPopUp.action = #selector(kindChosen(_:))
        kindPopUp.setAccessibilityIdentifier("search.kind")

        idField.placeholderString = "Catalog and number"
        idField.setAccessibilityIdentifier("search.id")
        idField.delegate = self
        catalogPopUp.target = self
        catalogPopUp.action = #selector(catalogChosen(_:))
        catalogPopUp.setAccessibilityIdentifier("search.catalog")
        catalogPopUp.toolTip = "Insert a catalog"
        let idRow = NSStackView(views: [idField, catalogPopUp])
        idRow.spacing = 8
        catalogPopUp.setContentHuggingPriority(.required, for: .horizontal)

        filterField.placeholderString = "Filter"
        filterField.delegate = self
        filterField.target = self
        filterField.action = #selector(filterChanged(_:))
        filterField.setAccessibilityIdentifier("search.filter")

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("name"))
        column.resizingMask = .autoresizingMask
        nameTable.addTableColumn(column)
        nameTable.headerView = nil
        nameTable.allowsEmptySelection = false
        nameTable.dataSource = self
        nameTable.delegate = self
        nameTable.target = self
        nameTable.doubleAction = #selector(find(_:))
        nameTable.setAccessibilityIdentifier("search.names")
        let scroll = NSScrollView()
        scroll.documentView = nameTable
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        scroll.heightAnchor.constraint(equalToConstant: 170).isActive = true

        onlineField.placeholderString = "Object name, for example M 31"
        onlineField.setAccessibilityIdentifier("search.online")
        onlineField.delegate = self
        serverPopUp.setAccessibilityIdentifier("search.server")
        sourceControl.segmentStyle = .rounded
        sourceControl.trackingMode = .selectOne
        sourceControl.setAccessibilityIdentifier("search.source")

        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.isDisplayedWhenStopped = false
        // Celeste waits for the server on the main thread.
        spinner.usesThreadedAnimation = true
        messageLabel.textColor = .systemRed
        messageLabel.setAccessibilityIdentifier("search.message")
        let messageRow = NSStackView(views: [spinner, messageLabel])
        messageRow.spacing = 6
        messageRow.alignment = .firstBaseline

        grid.addRow(with: [label("Search for:"), kindPopUp])
        grid.addRow(with: [label("Object:"), idRow])
        grid.addRow(with: [label("Name:"), filterField])
        grid.addRow(with: [NSGridCell.emptyContentView, scroll])
        grid.addRow(with: [label("Name:"), onlineField])
        grid.addRow(with: [label("Server:"), serverPopUp])
        grid.addRow(with: [label("Source:"), sourceControl])
        grid.addRow(with: [NSGridCell.emptyContentView, messageRow])
        grid.rowSpacing = 10
        grid.columnSpacing = 8
        grid.column(at: 0).xPlacement = .trailing
        grid.column(at: 1).width = 300
        grid.rowAlignment = .firstBaseline
        grid.row(at: Row.list.rawValue).rowAlignment = .none
        for row in [Row.catalog, .filter, .online] {
            grid.cell(atColumnIndex: 1, rowIndex: row.rawValue).xPlacement = .fill
        }
        grid.cell(atColumnIndex: 1, rowIndex: Row.list.rawValue).xPlacement = .fill

        findButton.target = self
        findButton.action = #selector(find(_:))
        findButton.keyEquivalent = "\r"
        findButton.setAccessibilityIdentifier("search.find")
        infoButton.target = self
        infoButton.action = #selector(findInfo(_:))
        infoButton.setAccessibilityIdentifier("search.info")
        let content = NSView()
        for view in [grid, infoButton, findButton] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            grid.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            grid.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            grid.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            // Object Info on the left, Find (the default button) on the right.
            findButton.topAnchor.constraint(equalTo: grid.bottomAnchor, constant: 16),
            findButton.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            findButton.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            infoButton.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            infoButton.firstBaselineAnchor.constraint(equalTo: findButton.firstBaselineAnchor),
            infoButton.trailingAnchor.constraint(
                lessThanOrEqualTo: findButton.leadingAnchor, constant: -12),
        ])
        panel.contentView = content
    }

    // MARK: Kinds

    private func reload() {
        let titles = source.searchKindTitles()
        kindPopUp.removeAllItems()
        let menu = kindPopUp.menu ?? NSMenu()
        for number in source.searchKindOrder() {
            let kind = number.intValue
            if kind < 0 {
                if menu.items.last.map({ !$0.isSeparatorItem }) ?? false {
                    menu.addItem(.separator())
                }
            } else if kind < titles.count {
                let item = NSMenuItem(title: titles[kind], action: nil, keyEquivalent: "")
                item.tag = kind
                menu.addItem(item)
            }
        }
        serverPopUp.removeAllItems()
        serverPopUp.addItems(withTitles: source.onlineServers())
        let server = source.onlineServer()
        if server >= 0, server < serverPopUp.numberOfItems { serverPopUp.selectItem(at: server) }
        let sources = source.onlineSources()
        sourceControl.segmentCount = sources.count
        for (segment, title) in sources.enumerated() {
            sourceControl.setLabel(title, forSegment: segment)
            sourceControl.setWidth(0, forSegment: segment)
        }
        let selected = source.onlineSource()
        if selected >= 0, selected < sources.count { sourceControl.selectedSegment = selected }
        apply(kind: source.currentSearchKind())
    }

    private var style: Style { Style(rawValue: source.style(forKind: kind)) ?? .catalog }

    @objc private func kindChosen(_ sender: Any?) {
        apply(kind: kindPopUp.selectedTag())
    }

    /// Show the kind's fields, as the pop-up does, for tests.
    @objc(selectKind:)
    public func select(kind: Int) {
        apply(kind: kind)
    }

    private func apply(kind: Int) {
        if kindPopUp.indexOfItem(withTag: kind) < 0,
            let first = kindPopUp.itemArray.first(
                where: { !$0.isSeparatorItem })
        {
            self.kind = first.tag
        } else {
            self.kind = kind
        }
        kindPopUp.selectItem(withTag: self.kind)
        let style = self.style
        show(rows: [.catalog], when: style == .catalog)
        show(rows: [.filter, .list], when: style == .list || style == .filtered)
        show(rows: [.online, .server, .source], when: style == .online)
        catalogs = style == .catalog ? source.catalogs(forKind: self.kind) : []
        catalogPopUp.removeAllItems()
        catalogPopUp.addItem(withTitle: "Catalog")
        catalogPopUp.addItems(withTitles: catalogs)
        catalogPopUp.isHidden = catalogs.isEmpty
        idField.stringValue = ""
        // Celeste filters comets and asteroids when the typing pauses.
        filterField.sendsSearchStringImmediately = style == .list
        filterField.stringValue = style == .filtered ? source.filter(forKind: self.kind) : ""
        names = []
        if style == .list || style == .filtered { loadNames() }
        setMessage("")
        updateButtons()
        fitToContent()
        focus()
    }

    private func show(rows: [Row], when visible: Bool) {
        for row in rows { grid.row(at: row.rawValue).isHidden = !visible }
    }

    private func focus() {
        guard let panel = window else { return }
        switch style {
        case .catalog: panel.makeFirstResponder(idField)
        case .list, .filtered: panel.makeFirstResponder(filterField)
        case .online: panel.makeFirstResponder(onlineField)
        }
    }

    /// Keep the panel's top edge where it is as rows come and go.
    private func fitToContent() {
        guard let panel = window, let content = panel.contentView else { return }
        content.layoutSubtreeIfNeeded()
        let size = content.fittingSize
        var frame = panel.frameRect(forContentRect: NSRect(origin: .zero, size: size))
        frame.origin.x = panel.frame.minX
        frame.origin.y = panel.frame.maxY - frame.height
        panel.setFrame(frame, display: panel.isVisible)
    }

    // MARK: Catalogs and names

    @objc private func catalogChosen(_ sender: Any?) {
        let index = catalogPopUp.indexOfSelectedItem - 1
        guard index >= 0, index < catalogs.count else { return }
        insert(catalog: catalogs[index])
    }

    /// Put `catalog` in front of the number, in place of the catalog typed
    /// there, as the catalog pop-up does.
    @objc(insertCatalog:)
    public func insert(catalog: String) {
        var rest = idField.stringValue
        let typed = catalogs.filter { rest.uppercased().hasPrefix($0.uppercased()) }
        if let longest = typed.max(by: { $0.count < $1.count }) {
            rest = String(rest.dropFirst(longest.count))
        }
        idField.stringValue = catalog + rest
        window?.makeFirstResponder(idField)
        idField.currentEditor()?.selectedRange = NSRange(
            location: (idField.stringValue as NSString).length, length: 0)
        updateButtons()
    }

    private func loadNames() {
        if style == .filtered {
            names = source.names(forKind: kind, filter: filterField.stringValue)
            rows = Array(names.indices)
        } else {
            if names.isEmpty { names = source.names(forKind: kind, filter: "") }
            let filter = filterField.stringValue.trimmingCharacters(in: .whitespaces)
            rows = names.indices.filter {
                filter.isEmpty
                    || names[$0].range(
                        of: filter, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            }
        }
        nameTable.reloadData()
        if !rows.isEmpty {
            nameTable.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
            nameTable.scrollRowToVisible(0)
        }
        updateButtons()
    }

    @objc(filterChanged:)
    public func filterChanged(_ sender: Any?) {
        loadNames()
        setMessage("")
    }

    /// The names the list shows, for tests.
    @objc public var shownNames: [String] { rows.map { names[$0] } }

    /// Choose a row of the list, for tests.
    @objc(selectNameAt:)
    public func selectName(at row: Int) {
        guard row >= 0, row < rows.count else { return }
        nameTable.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
    }

    public func numberOfRows(in tableView: NSTableView) -> Int { rows.count }

    public func tableViewSelectionDidChange(_ notification: Notification) {
        updateButtons()
    }

    public func controlTextDidChange(_ notification: Notification) {
        if notification.object as? NSTextField === idField
            || notification.object as? NSTextField === onlineField
        {
            updateButtons()
        }
    }

    public func tableView(
        _ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int
    ) -> NSView? {
        let identifier = NSUserInterfaceItemIdentifier("nameCell")
        let cell =
            tableView.makeView(withIdentifier: identifier, owner: self) as? NSTableCellView
            ?? {
                let cell = NSTableCellView()
                cell.identifier = identifier
                let text = NSTextField(labelWithString: "")
                text.lineBreakMode = .byTruncatingTail
                text.translatesAutoresizingMaskIntoConstraints = false
                cell.addSubview(text)
                cell.textField = text
                NSLayoutConstraint.activate([
                    text.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 4),
                    text.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -4),
                    text.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                ])
                return cell
            }()
        cell.textField?.stringValue = row < rows.count ? names[rows[row]] : ""
        return cell
    }

    /// The arrow keys move through the list while typing in the filter.
    public func control(
        _ control: NSControl, textView: NSTextView, doCommandBy selector: Selector
    ) -> Bool {
        guard control === filterField, !rows.isEmpty else { return false }
        let step: Int
        switch selector {
        case #selector(NSResponder.moveUp(_:)): step = -1
        case #selector(NSResponder.moveDown(_:)): step = 1
        default: return false
        }
        let row = min(max(nameTable.selectedRow + step, 0), rows.count - 1)
        nameTable.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        nameTable.scrollRowToVisible(row)
        return true
    }

    // MARK: Searching

    @objc(find:)
    public func find(_ sender: Any?) { search(info: false) }

    @objc(findInfo:)
    public func findInfo(_ sender: Any?) { search(info: true) }

    /// The object typed or chosen for the kind shown, with its place in the
    /// kind's names (-1 for a typed one); nil when there is none.
    private var chosen: (text: String, index: Int)? {
        switch style {
        case .catalog, .online:
            let text = (style == .catalog ? idField : onlineField).stringValue
            return text.trimmingCharacters(in: .whitespaces).isEmpty ? nil : (text, -1)
        case .list, .filtered:
            let row = nameTable.selectedRow
            guard row >= 0, row < rows.count else { return nil }
            return (names[rows[row]], rows[row])
        }
    }

    /// Object Info is available only with an object to show, as the text and
    /// list change; for tests after setting a field.
    @objc public func updateButtons() {
        infoButton.isEnabled = chosen != nil
    }

    private func search(info: Bool) {
        let object = chosen
        // Object Info is unavailable without an object; Find says what is missing.
        if info && object == nil {
            updateButtons()
            return
        }
        let text = object?.text ?? ""
        let index = object?.index ?? -1
        if style == .online {
            setMessage("Searching…")
            messageLabel.textColor = .secondaryLabelColor
            spinner.startAnimation(nil)
            window?.displayIfNeeded()
        }
        searchCount += 1
        let result = source.find(
            kind: kind, text: text, index: index, server: serverPopUp.indexOfSelectedItem,
            source: sourceControl.selectedSegment, info: info)
        spinner.stopAnimation(nil)
        setMessage(result)
    }

    private func setMessage(_ text: String) {
        message = text
        messageLabel.textColor = .systemRed
        messageLabel.stringValue = text
        let hidden = text.isEmpty
        if grid.row(at: Row.message.rawValue).isHidden != hidden {
            grid.row(at: Row.message.rawValue).isHidden = hidden
            fitToContent()
        }
    }
}
