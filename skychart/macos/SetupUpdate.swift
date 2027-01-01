// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Setup > Update on macOS: the Lazarus page fu_config_internet laid out as
/// a Mac settings window. Its four tabs stay tabs, bound to the page's tab
/// control, so Celeste can still open the window at a given tab.
struct UpdateSetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        TabView(selection: model.choice("PageControl1")) {
            ElementsPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("PageElem")) }
                .tag(0)
            OnlinePicturesPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("PagePict")) }
                .tag(1)
            SatellitesPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("PageArtSat")) }
                .tag(2)
            ProxyPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("PageProxy")) }
                .tag(3)
        }
        .padding(16)
        .frame(width: 720, height: 560)
    }
}

/// A group's title, above its rows. The page's titles end in a note in
/// parentheses, such as "(one URL by line)", shown on its own line.
private struct GroupTitle: View {
    let text: String

    var body: some View {
        let parts = text.trimmingCharacters(in: .whitespaces).split(
            separator: "(", maxSplits: 1)
        VStack(alignment: .leading, spacing: 2) {
            Text(parts.first.map { $0.trimmingCharacters(in: .whitespaces) } ?? "")
                .font(.headline)
                .fixedSize()
            if parts.count > 1 {
                Text("(" + parts[1])
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .fixedSize()
            }
        }
    }
}

/// A list of URLs: a title, then the list, with + and − and the page's
/// presets below it.
private struct URLList: View {
    @ObservedObject var model: SetupModel
    let title: String
    let list: String
    let presets: [String]

    // The page's title ends in "(one URL by line)", which a list needs not say.
    private var heading: String {
        let text = model.label(title)
        let cut = text.firstIndex(of: "(") ?? text.endIndex
        return String(text[..<cut]).trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(heading)
                .font(.headline)
                .fixedSize()
            SetupListEditor(model: model, source: .lines(list), presets: presets)
                .frame(minHeight: 110)
        }
    }
}

/// Where Celeste downloads comet and asteroid orbital elements.
struct ElementsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            URLList(
                model: model, title: "GroupBox3", list: "CometUrlList",
                presets: ["comdefault", "commpc", "comvanbuitenen"])
            URLList(
                model: model, title: "GroupBox4", list: "AsteroidUrlList",
                presets: ["astdefault", "astcdc", "astcdcneo", "mpcorb"])
        }
    }
}

/// Where Celeste downloads artificial satellite elements.
struct SatellitesPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            URLList(
                model: model, title: "GroupBox6", list: "TLEUrlList",
                presets: ["tlecelestrack", "tleinfo", "tlemanual"])
        }
    }
}

/// The servers Celeste asks for DSS pictures: a name and a URL each.
struct OnlinePicturesPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GroupTitle(text: model.label("GroupBox5"))
            SetupListEditor(
                model: model, source: .grid("DSSpictures"), presets: ["DefaultDSS"])
        }
    }
}

/// The proxy Celeste connects through, the FTP password, and whether it
/// asks before connecting.
private struct ProxyPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ProxyControls(model: model)
            Divider()
            SetupToggle(model: model, name: "CheckBox1")
            Spacer()
        }
    }
}

/// The proxy and the FTP password; Settings > Network shows them on macOS.
struct ProxyControls: View {
    @ObservedObject var model: SetupModel

    // Laid out as the other sections of Settings: a title, rows with their
    // label beside the control, and a note.
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(text: "Proxy")
                SetupToggle(model: model, name: "httpproxy")
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    SetupToggle(model: model, name: "SocksProxy")
                    if model.shown("SocksType") {
                        SetupPopup(model: model, name: "SocksType")
                    }
                }
                // The page shows the server's fields only with a proxy on.
                if model.shown("Panel2") {
                    SetupForm {
                        LabeledRow(model.label("Label2")) {
                            SetupField(
                                model: model, name: "proxyhost", width: 220, alignment: .leading)
                        }
                        LabeledRow(model.label("Label3")) {
                            SetupField(
                                model: model, name: "proxyport", width: 80, alignment: .leading)
                        }
                        LabeledRow(model.label("Label4")) {
                            SetupField(
                                model: model, name: "proxyuser", width: 180, alignment: .leading)
                        }
                        LabeledRow(model.label("Label5")) {
                            SetupSecureField(model: model, name: "proxypass", width: 180)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 20)
                }
                Note(text: "Downloads and online lookups go through the proxy.")
            }
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(text: "FTP")
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(model.label("Label1"))
                        .fixedSize()
                    SetupField(model: model, name: "anonpass", width: 180, alignment: .leading)
                    Spacer(minLength: 0)
                }
                SetupToggle(model: model, name: "ftppassive")
                Note(text: "The anonymous password is sent to FTP servers that ask for one.")
            }
        }
    }
}

/// A section's title, as the panes of Settings show it.
private struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A note under a section, as the panes of Settings show it.
private struct Note: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A row of a form whose labels, as in Settings, end in no colon; the
/// controls line up with the rows above.
private struct LabeledRow<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .fixedSize()
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                content
            }
            .alignmentGuide(.setupColumn) { $0[.leading] }
        }
    }
}

/// A password field. The page keeps each key as it is typed, as its own
/// field does.
struct SetupSecureField: View {
    @ObservedObject var model: SetupModel
    let name: String
    var width: CGFloat = 200

    var body: some View {
        SecureField(
            model.label(name),
            text: Binding(
                get: { model.text(name) },
                set: { model.commit(name, $0) })
        )
        .labelsHidden()
        .frame(width: width)
        .disabled(!model.enabled(name))
        .accessibilityIdentifier("setup." + name)
    }
}

/// What a list editor shows: a memo's lines, one entry each, or a string
/// grid's rows below its title row, one entry of a cell per column.
enum SetupListSource {
    case lines(String)
    case grid(String)

    var name: String {
        switch self {
        case .lines(let name), .grid(let name): return name
        }
    }
}

/// A list as a Mac table, as in System Settings: each entry is edited in
/// place, + adds one and − removes the selected ones, and the pull-down
/// menu below fills the list with one of the page's presets. A preset asks
/// first when the list holds entries of the user's own, which it would
/// remove. Every change goes to the page as it is made, through its own
/// memo or grid, so the page's rules still apply.
struct SetupListEditor: NSViewRepresentable {
    @ObservedObject var model: SetupModel
    let source: SetupListSource
    let presets: [String]

    func makeCoordinator() -> SetupListController {
        SetupListController(model: model, source: source, presets: presets)
    }

    func makeNSView(context: Context) -> NSView { context.coordinator.view }

    func updateNSView(_ view: NSView, context: Context) {
        context.coordinator.model = model
        context.coordinator.refresh()
    }
}

/// One entry of a list: where it is on the page (a memo line or a grid
/// row) and its values, one per column.
struct SetupListEntry: Equatable {
    var place: Int
    var values: [String]

    var isEmpty: Bool { values.allSatisfy { $0.isEmpty } }
}

@MainActor
final class SetupListController: NSObject, NSTableViewDataSource, NSTableViewDelegate,
    NSTextFieldDelegate
{
    var model: SetupModel
    let source: SetupListSource
    let presets: [String]
    let view = NSView()
    private let table = NSTableView()
    private let edit = NSSegmentedControl()
    private let presetMenu = NSPopUpButton(frame: .zero, pullsDown: true)
    private var entries: [SetupListEntry] = []
    /// An entry added with +, kept here until it is given a value.
    private var added: SetupListEntry?

    init(model: SetupModel, source: SetupListSource, presets: [String]) {
        self.model = model
        self.source = source
        self.presets = presets
        super.init()
        build()
        refresh()
    }

    private var columns: Int {
        if case .grid = source { return 2 }
        return 1
    }

    private var identifier: String { "setup.list." + source.name }

    // MARK: Reading and writing the page

    /// The page's entries, leaving out empty lines and rows.
    private func pageEntries() -> [SetupListEntry] {
        switch source {
        case .lines(let name):
            return Self.lines(model.text(name)).enumerated().map {
                SetupListEntry(place: $0.offset, values: [$0.element])
            }
        case .grid(let name):
            let rows = model.rows(name)
            guard rows > 1 else { return [] }
            return (1..<rows).compactMap { row in
                let entry = SetupListEntry(
                    place: row, values: (0..<2).map { model.cell(name, $0, row) })
                return entry.isEmpty ? nil : entry
            }
        }
    }

    static func lines(_ text: String) -> [String] {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// The page's state, to put back after a preset is looked at.
    private func snapshot() -> [[String]] {
        switch source {
        case .lines(let name):
            return [[model.text(name)]]
        case .grid(let name):
            return (0..<model.rows(name)).map { row in
                (0..<2).map { model.cell(name, $0, row) }
            }
        }
    }

    private func restore(_ state: [[String]]) {
        switch source {
        case .lines(let name):
            model.controls.setText(state.first?.first ?? "", of: name)
        case .grid(let name):
            for (row, values) in state.enumerated() where row > 0 {
                for (column, value) in values.enumerated()
                where model.cell(name, column, row) != value {
                    model.controls.setCell(value, of: name, column: column, row: row)
                }
            }
        }
    }

    /// What a preset would put in the list: the page's button is pressed,
    /// its entries read, and the list put back as it was.
    private func entries(of preset: String) -> [[String]] {
        let state = snapshot()
        model.controls.press(preset)
        let values = pageEntries().map(\.values)
        restore(state)
        return values
    }

    /// Writes the entries to the page: a memo's lines, or the grid rows
    /// that changed. A grid row removed is emptied, so the rows after it
    /// keep their place, as Pictures' chosen server does.
    private func write(_ new: [SetupListEntry], removed: [SetupListEntry] = []) {
        switch source {
        case .lines(let name):
            let text = new.map { $0.values[0] }.filter { !$0.isEmpty }.joined(separator: "\n")
            model.commit(name, text)
        case .grid(let name):
            for entry in removed {
                for column in 0..<2 { model.setCell(name, column, entry.place, "") }
            }
            for entry in new {
                for column in 0..<2 {
                    let value = entry.values[column]
                    if model.cell(name, column, entry.place) != value {
                        model.setCell(name, column, entry.place, value)
                    }
                }
            }
        }
    }

    // MARK: Layout

    private func build() {
        table.identifier = NSUserInterfaceItemIdentifier(identifier)
        table.dataSource = self
        table.delegate = self
        table.allowsMultipleSelection = true
        table.usesAlternatingRowBackgroundColors = true
        table.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        if #available(macOS 11, *) { table.style = .fullWidth }
        for column in 0..<columns {
            let item = NSTableColumn(
                identifier: NSUserInterfaceItemIdentifier("list.column.\(column)"))
            item.resizingMask = .autoresizingMask
            if columns > 1 {
                item.title = model.cell(source.name, column, 0)
                item.width = column == 0 ? 170 : 330
            }
            table.addTableColumn(item)
        }
        if columns == 1 { table.headerView = nil }

        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .bezelBorder

        edit.segmentCount = 2
        edit.trackingMode = .momentary
        edit.segmentStyle = .smallSquare
        edit.setImage(NSImage(named: NSImage.addTemplateName), forSegment: 0)
        edit.setImage(NSImage(named: NSImage.removeTemplateName), forSegment: 1)
        edit.setToolTip("Add", forSegment: 0)
        edit.setToolTip("Remove", forSegment: 1)
        for segment in 0..<2 { edit.setWidth(24, forSegment: segment) }
        edit.target = self
        edit.action = #selector(editList(_:))
        edit.identifier = NSUserInterfaceItemIdentifier(identifier + ".edit")

        presetMenu.controlSize = .small
        presetMenu.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        presetMenu.addItem(withTitle: "Use Preset")
        for preset in presets {
            presetMenu.addItem(withTitle: model.label(preset))
            presetMenu.lastItem?.representedObject = preset
        }
        presetMenu.target = self
        presetMenu.action = #selector(choosePreset(_:))
        presetMenu.identifier = NSUserInterfaceItemIdentifier(identifier + ".presets")
        presetMenu.isHidden = presets.isEmpty

        for part in [scroll, edit, presetMenu] as [NSView] {
            part.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(part)
        }
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 80),
            edit.topAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -1),
            edit.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            edit.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            presetMenu.centerYAnchor.constraint(equalTo: edit.centerYAnchor),
            presetMenu.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    /// Shows the page's entries, unless one is being edited.
    func refresh() {
        let enabled = model.enabled(source.name)
        edit.setEnabled(enabled, forSegment: 0)
        edit.setEnabled(enabled && !table.selectedRowIndexes.isEmpty, forSegment: 1)
        presetMenu.isEnabled = enabled
        guard !isEditing else { return }
        let page = pageEntries()
        // A new entry waiting to be typed in stays, unless the page changed.
        if page != entries {
            entries = page
            added = nil
            table.reloadData()
        }
    }

    private var shown: [SetupListEntry] { entries + (added.map { [$0] } ?? []) }

    /// Whether one of the table's entries has the keyboard: the table's
    /// editedRow is not set when a cell's field is edited directly.
    private var isEditing: Bool {
        if table.editedRow >= 0 { return true }
        guard let editor = table.window?.firstResponder as? NSTextView,
            let field = editor.delegate as? NSView
        else { return false }
        return field.isDescendant(of: table)
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { shown.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int)
        -> NSView?
    {
        let column = tableColumn.map { tableView.tableColumns.firstIndex(of: $0) ?? 0 } ?? 0
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.isEditable = model.enabled(source.name)
        field.lineBreakMode = .byTruncatingMiddle
        field.cell?.usesSingleLineMode = true
        field.stringValue = row < shown.count ? shown[row].values[column] : ""
        field.tag = column
        field.delegate = self
        field.identifier = NSUserInterfaceItemIdentifier(identifier + ".cell")
        let cell = NSTableCellView()
        cell.textField = field
        field.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(field)
        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 2),
            field.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -2),
            field.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
        ])
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        edit.setEnabled(
            model.enabled(source.name) && !table.selectedRowIndexes.isEmpty, forSegment: 1)
    }

    /// A URL must stay as typed: a smart quote or dash, or a link, put in
    /// it as it is typed would break the download.
    func control(_ control: NSControl, textShouldBeginEditing fieldEditor: NSText) -> Bool {
        if let editor = fieldEditor as? NSTextView {
            editor.isAutomaticQuoteSubstitutionEnabled = false
            editor.isAutomaticDashSubstitutionEnabled = false
            editor.isAutomaticTextReplacementEnabled = false
            editor.isAutomaticLinkDetectionEnabled = false
            editor.isAutomaticSpellingCorrectionEnabled = false
        }
        return true
    }

    /// Each change goes to the page as it is typed, so closing the window
    /// while an entry is edited keeps what was typed.
    func controlTextDidChange(_ notification: Notification) {
        guard let field = notification.object as? NSTextField else { return }
        let row = table.row(for: field)
        guard row >= 0, row < shown.count else { return }
        let value = field.stringValue.trimmingCharacters(in: .whitespaces)
        if row == entries.count, var entry = added {
            entry.values[field.tag] = value
            entries.append(entry)
            added = nil
        } else {
            entries[row].values[field.tag] = value
        }
        write(entries)
    }

    /// When editing ends, an entry left empty is removed.
    func controlTextDidEndEditing(_ notification: Notification) {
        guard let field = notification.object as? NSTextField else { return }
        let row = table.row(for: field)
        guard row >= 0, row < shown.count else { return }
        var list = shown
        list[row].values[field.tag] = field.stringValue.trimmingCharacters(in: .whitespaces)
        added = nil
        let removed = list.filter(\.isEmpty)
        let kept = list.filter { !$0.isEmpty }
        // After the edit ends, so the table is not reloaded under it.
        let saved = Set(entries.map(\.place))
        DispatchQueue.main.async { [self] in
            write(kept, removed: removed.filter { saved.contains($0.place) })
            refresh()
        }
    }

    // MARK: Actions

    @objc func editList(_ sender: NSSegmentedControl) {
        if sender.selectedSegment == 0 {
            add()
        } else {
            remove()
        }
    }

    private func add() {
        guard !isEditing else { return }
        let place: Int
        switch source {
        case .lines:
            place = entries.count
        case .grid(let name):
            let used = Set(entries.map(\.place))
            guard let free = (1..<max(model.rows(name), 1)).first(where: { !used.contains($0) })
            else {
                NSSound.beep()
                return
            }
            place = free
        }
        added = SetupListEntry(place: place, values: Array(repeating: "", count: columns))
        table.reloadData()
        let row = shown.count - 1
        table.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        table.scrollRowToVisible(row)
        // The new row's field takes the keyboard once the row is laid out
        // in the window: before that, neither editColumn nor the window can
        // start editing it.
        table.layoutSubtreeIfNeeded()
        let cell = table.view(atColumn: 0, row: row, makeIfNecessary: true) as? NSTableCellView
        if let field = cell?.textField, let window = field.window {
            window.makeFirstResponder(field)
        } else {
            DispatchQueue.main.async { [self] in
                let cell = table.view(atColumn: 0, row: row, makeIfNecessary: true)
                if let field = (cell as? NSTableCellView)?.textField {
                    field.window?.makeFirstResponder(field)
                }
            }
        }
    }

    private func remove() {
        let rows = table.selectedRowIndexes.filter { $0 < entries.count }
        guard !rows.isEmpty else { return }
        let removed = rows.map { entries[$0] }
        let kept = entries.enumerated().filter { !rows.contains($0.offset) }.map(\.element)
        table.deselectAll(nil)
        write(kept, removed: removed)
        refresh()
    }

    @objc func choosePreset(_ sender: NSPopUpButton) {
        guard let preset = sender.selectedItem?.representedObject as? String else { return }
        let title = sender.selectedItem?.title ?? ""
        let chosen = entries(of: preset)
        let current = entries.map(\.values)
        guard chosen != current else { return }
        // Entries no preset holds are the user's own.
        let known = Set(presets.flatMap { entries(of: $0) })
        let own = current.filter { !known.contains($0) }
        let apply = { [self] in
            model.press(preset)
            refresh()
        }
        guard !own.isEmpty else {
            apply()
            return
        }
        let alert = NSAlert()
        alert.messageText = "Replace the list with “\(title)”?"
        alert.informativeText =
            own.count == 1
            ? "The list has an entry you added. It will be removed."
            : "The list has \(own.count) entries you added. They will be removed."
        alert.addButton(withTitle: "Replace")
        alert.addButton(withTitle: "Cancel")
        if let window = view.window {
            alert.beginSheetModal(for: window) { response in
                if response == .alertFirstButtonReturn { apply() }
            }
        } else if alert.runModal() == .alertFirstButtonReturn {
            apply()
        }
    }
}
