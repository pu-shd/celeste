// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers

/// What Customize Extra Tools asks Celeste. Pascal implements it.
@objc(CDCExtraToolsActions)
protocol ExtraToolsActions: NSObjectProtocol {
    /// Done: the new items of each Extra Tools bar, by Celeste toolbar names, with
    /// `Divider` for a divider. Celeste lays them out and saves them.
    func apply(_ bars: [[String]])
}

/// Customize Extra Tools: a sheet, in the style of Customize Toolbar, that adds,
/// removes and orders the items of Celeste's Lazarus toolbars (the object bar and
/// the left and right bars), called Extra Tools on macOS.
///
/// Pascal sends the items the Toolbar Editor offers, each bar's items and default
/// set, and the items the main toolbar uses. Nothing changes until Done, which
/// sends every bar back.
@MainActor
@objc(CDCExtraTools)
final class ExtraTools: NSObject, @preconcurrency ObservableObject {
    let objectWillChange = ObservableObjectPublisher()

    /// The name Celeste's toolbar settings use for a divider.
    nonisolated static let dividerName = "Divider"

    struct Tool: Identifiable, Equatable {
        let name: String
        let label: String
        let help: String
        let icon: Int
        let png: Data?
        var id: String { name }

        static func == (a: Tool, b: Tool) -> Bool { a.name == b.name && a.label == b.label }
    }

    /// The sheet shown last, for tests.
    @objc static private(set) weak var current: ExtraTools?

    private let actions: ExtraToolsActions
    private var pendingCatalog: [Tool] = []
    private(set) var catalog: [Tool] = []
    private(set) var titles: [String] = ["", "", ""]
    private var saved: [[String]] = [[], [], []]
    private(set) var defaults: [[String]] = [[], [], []]
    private var elsewhere = Set<String>()
    private(set) var bars: [[String]] = [[], [], []]
    @objc private(set) var selectedBar = 0
    /// An item is being dragged over the drop zone, which then lights up.
    /// It lives here: the build VM's toolchain cannot compile @State.
    var dropTargeted = false {
        willSet { if newValue != dropTargeted { objectWillChange.send() } }
    }
    private var sheet: NSWindow?
    private weak var parent: NSWindow?
    private var images: [String: NSImage] = [:]

    init(actions: ExtraToolsActions) {
        self.actions = actions
        super.init()
    }

    @objc static func make(actions: ExtraToolsActions) -> ExtraTools {
        ExtraTools(actions: actions)
    }

    // MARK: Data, sent by Pascal

    @objc func beginCatalog() { pendingCatalog = [] }

    @objc func addTool(_ name: String, label: String, help: String, icon: Int, png: Data?) {
        guard !pendingCatalog.contains(where: { $0.name == name }) else { return }
        pendingCatalog.append(
            Tool(
                name: name, label: label, help: help, icon: icon,
                png: png?.isEmpty == false ? png : nil))
    }

    @objc func commitCatalog() {
        catalog = pendingCatalog
        pendingCatalog = []
        images = [:]
        changed()
    }

    @objc var hasCatalog: Bool { !catalog.isEmpty }

    /// Bar `index` (0 top, 1 left, 2 right): its title, items and default set.
    @objc func setBar(_ index: Int, title: String, names: [String], defaults: [String]) {
        guard (0..<3).contains(index) else { return }
        titles[index] = title
        saved[index] = names
        self.defaults[index] = defaults
    }

    /// Items the main toolbar shows; the Toolbar Editor puts an item in one bar only.
    @objc func setElsewhere(_ names: [String]) { elsewhere = Set(names) }

    // MARK: The sheet

    /// Show the sheet on `window` with bar `bar` chosen.
    @objc func show(in window: NSWindow, bar: Int) {
        guard sheet == nil else { return }
        bars = saved
        selectedBar = (0..<3).contains(bar) ? bar : 0
        let controller = NSHostingController(rootView: ExtraToolsView(model: self))
        let panel = NSWindow(contentViewController: controller)
        panel.title = "Customize Extra Tools"
        panel.setContentSize(NSSize(width: 820, height: 640))
        sheet = panel
        parent = window
        Self.current = self
        changed()
        window.beginSheet(panel, completionHandler: nil)
    }

    @objc var isShown: Bool { sheet != nil }

    @objc func done() {
        let result = bars
        close()
        actions.apply(result)
    }

    @objc func cancel() { close() }

    private func close() {
        guard let panel = sheet else { return }
        sheet = nil
        if let parent = parent { parent.endSheet(panel) } else { panel.orderOut(nil) }
        parent = nil
    }

    // MARK: Editing the chosen bar

    @objc func selectBar(_ index: Int) {
        guard (0..<3).contains(index) else { return }
        selectedBar = index
        changed()
    }

    /// Whether `name` can go into a bar: dividers always, other items once.
    @objc func isAvailable(_ name: String) -> Bool {
        name == Self.dividerName
            || !(elsewhere.contains(name) || bars.contains { $0.contains(name) })
    }

    /// Where an item that cannot be added is, for its tooltip.
    func placeOf(_ name: String) -> String? {
        if let index = bars.firstIndex(where: { $0.contains(name) }) { return titles[index] }
        return elsewhere.contains(name) ? "Toolbar" : nil
    }

    /// Add `name` to the chosen bar before `index`, or at its end for -1.
    @objc func insert(_ name: String, at index: Int) {
        guard isAvailable(name), tool(named: name) != nil else { return }
        var bar = bars[selectedBar]
        bar.insert(name, at: (0...bar.count).contains(index) ? index : bar.count)
        bars[selectedBar] = bar
        changed()
    }

    @objc func remove(at index: Int) {
        guard bars[selectedBar].indices.contains(index) else { return }
        bars[selectedBar].remove(at: index)
        changed()
    }

    /// Move the item at `from` before the item at `to`, or to the end for -1.
    @objc func move(from: Int, to: Int) {
        var bar = bars[selectedBar]
        guard bar.indices.contains(from) else { return }
        let name = bar.remove(at: from)
        if to < 0 || to > bar.count + 1 {
            bar.append(name)
        } else {
            // `to` counts the item being moved; without it, later items move up one.
            bar.insert(name, at: min(to > from ? to - 1 : to, bar.count))
        }
        bars[selectedBar] = bar
        changed()
    }

    /// Replace the chosen bar with its default set, leaving out items another bar
    /// or the toolbar holds.
    @objc func useDefaults() {
        let others = Set(bars.enumerated().filter { $0.offset != selectedBar }.flatMap(\.element))
            .union(elsewhere)
        bars[selectedBar] = defaults[selectedBar].filter {
            $0 == Self.dividerName || (!others.contains($0) && tool(named: $0) != nil)
        }
        changed()
    }

    // MARK: For tests

    @objc func paletteNames() -> [String] { catalog.map(\.name) }

    @objc func barNames(_ index: Int) -> [String] {
        (0..<3).contains(index) ? bars[index] : []
    }

    @objc func defaultNames(_ index: Int) -> [String] {
        (0..<3).contains(index) ? defaults[index] : []
    }

    // MARK: Helpers

    func tool(named name: String) -> Tool? {
        catalog.first { $0.name == name }
    }

    /// The tool, or a stand-in for an item Celeste has but does not offer.
    func shownTool(_ name: String) -> Tool {
        tool(named: name) ?? Tool(name: name, label: name, help: name, icon: -1, png: nil)
    }

    func image(for tool: Tool) -> NSImage? {
        if let image = images[tool.name] { return image }
        let image =
            SymbolImages.toolbarImage(index: tool.icon, points: 17)
            ?? tool.png.flatMap { data in
                NSImage(data: data).map { image in
                    image.size = NSSize(width: 22, height: 22)
                    return image
                }
            }
            ?? (tool.name == Self.dividerName
                ? NSImage(systemSymbolName: "poweron", accessibilityDescription: tool.label)
                : nil)
        images[tool.name] = image
        return image
    }

    private func changed() { objectWillChange.send() }
}

// MARK: - Drag and drop

/// What a drag carries: a palette item, an item of the chosen bar, or the default set.
private enum Payload {
    case tool(String)
    case barItem(Int)
    case defaultSet

    init?(_ text: String) {
        if text == "set:" {
            self = .defaultSet
        } else if text.hasPrefix("tool:") {
            self = .tool(String(text.dropFirst(5)))
        } else if text.hasPrefix("bar:"), let index = Int(text.dropFirst(4)) {
            self = .barItem(index)
        } else {
            return nil
        }
    }

    static func provider(_ text: String) -> NSItemProvider {
        NSItemProvider(object: text as NSString)
    }

    /// Read the payload of a drop on the main queue.
    static func load(
        _ providers: [NSItemProvider], _ handle: @escaping @MainActor (Payload) -> Void
    )
        -> Bool
    {
        guard let provider = providers.first(where: { $0.canLoadObject(ofClass: NSString.self) })
        else { return false }
        _ = provider.loadObject(ofClass: NSString.self) { object, _ in
            guard let text = object as? NSString as String?, let payload = Payload(text) else {
                return
            }
            DispatchQueue.main.async { MainActor.assumeIsolated { handle(payload) } }
        }
        return true
    }
}

// MARK: - Views

struct ExtraToolsView: View {
    @ObservedObject var model: ExtraTools

    private var barIsVertical: Bool { model.selectedBar != 0 }

    /// The bars as they sit around the chart: left, top, right.
    static let tabOrder = [1, 0, 2]

    /// "Extra Tools top bar", for the chosen bar.
    private var barName: String {
        "Extra Tools \(model.titles[model.selectedBar].lowercased()) bar"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Spacer()
                Picker(
                    "Bar",
                    selection: Binding(
                        get: { model.selectedBar }, set: { model.selectBar($0) })
                ) {
                    ForEach(Self.tabOrder, id: \.self) { index in
                        Text(model.titles[index]).tag(index)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 360)
                Spacer()
            }
            // Unlike Customize Toolbar, the bar is built here and not on the
            // bars around the chart.
            VStack(alignment: .leading, spacing: 2) {
                Text("Build the \(barName) in this window")
                    .font(.headline)
                Text(
                    """
                    Drag items into the drop zone at the bottom of this window, \
                    not onto the bars around the chart. Click Done to update the bar.
                    """
                )
                .font(.callout)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
            Text("Drag your favorite items into the \(barName) drop zone below…")
            palette
            Text("… or drag the default set into the drop zone.")
            defaultSet
            Text(
                barIsVertical
                    ? "\(barName) drop zone, from top to bottom:"
                    : "\(barName) drop zone:"
            )
            .font(.headline)
            bar
            HStack {
                Text("Drag items out of the drop zone, or Control-click them, to remove them.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Done") { model.done() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(minWidth: 760, minHeight: 600)
    }

    private var palette: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 8)], spacing: 10) {
                ForEach(model.catalog) { tool in
                    let available = model.isAvailable(tool.name)
                    ToolTile(tool: tool, image: model.image(for: tool), dimmed: !available)
                        .help(
                            available
                                ? tool.help
                                : "\(tool.help) (in \(model.placeOf(tool.name) ?? "a bar"))"
                        )
                        .onTapGesture(count: 2) { model.insert(tool.name, at: -1) }
                        .onDrag {
                            Payload.provider(available ? "tool:\(tool.name)" : "none")
                        }
                }
            }
            .padding(8)
        }
        .frame(minHeight: 200)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
        // Dropping a bar item back on the palette removes it.
        .onDrop(of: [UTType.plainText], isTargeted: nil) { providers in
            Payload.load(providers) { payload in
                if case .barItem(let index) = payload { model.remove(at: index) }
            }
        }
    }

    private var defaultSet: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 4) {
                ForEach(Array(model.defaults[model.selectedBar].enumerated()), id: \.offset) {
                    _, name in
                    let tool = model.shownTool(name)
                    ToolTile(
                        tool: tool, image: model.image(for: tool), dimmed: false, compact: true)
                }
                if model.defaults[model.selectedBar].isEmpty {
                    Text("This bar is empty by default.")
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                }
            }
            .padding(6)
        }
        .frame(height: 62)
        .background(Color(NSColor.windowBackgroundColor).opacity(0.6))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.3)))
        .onDrag { Payload.provider("set:") }
        .onTapGesture(count: 2) { model.useDefaults() }
        .help("Drag into the bar, or double-click, to use the default set")
    }

    private var bar: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 4) {
                ForEach(Array(model.bars[model.selectedBar].enumerated()), id: \.offset) {
                    index, name in
                    let tool = model.shownTool(name)
                    ToolTile(tool: tool, image: model.image(for: tool), dimmed: false)
                        .help(tool.help)
                        .onDrag { Payload.provider("bar:\(index)") }
                        .onDrop(of: [UTType.plainText], isTargeted: nil) { providers in
                            drop(providers, before: index)
                        }
                        .contextMenu {
                            Button("Remove") { model.remove(at: index) }
                        }
                }
                // The end of the bar.
                ZStack {
                    Color.clear
                    if model.bars[model.selectedBar].isEmpty {
                        Text("Drop items here")
                            .foregroundColor(.secondary)
                    }
                }
                .frame(minWidth: 60, maxWidth: .infinity, minHeight: 60)
                .contentShape(Rectangle())
                .onDrop(of: [UTType.plainText], isTargeted: $model.dropTargeted) { providers in
                    drop(providers, before: -1)
                }
            }
            .padding(6)
        }
        .frame(height: 84)
        .background(
            model.dropTargeted
                ? Color.accentColor.opacity(0.12) : Color(NSColor.controlBackgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(
                    Color.accentColor.opacity(model.dropTargeted ? 1 : 0.6),
                    style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
        )
        .onDrop(of: [UTType.plainText], isTargeted: $model.dropTargeted) { providers in
            drop(providers, before: -1)
        }
    }

    private func drop(_ providers: [NSItemProvider], before index: Int) -> Bool {
        Payload.load(providers) { payload in
            switch payload {
            case .tool(let name): model.insert(name, at: index)
            case .barItem(let from): model.move(from: from, to: index)
            case .defaultSet: model.useDefaults()
            }
        }
    }
}

/// One item: its icon over its label, as in Customize Toolbar.
struct ToolTile: View {
    let tool: ExtraTools.Tool
    let image: NSImage?
    let dimmed: Bool
    var compact = false

    var body: some View {
        VStack(spacing: 3) {
            Group {
                if let image = image {
                    Image(nsImage: image)
                        .renderingMode(image.isTemplate ? .template : .original)
                } else {
                    Image(systemName: "square.dashed")
                }
            }
            .frame(width: 28, height: 24)
            .foregroundColor(.primary)
            if !compact {
                Text(tool.label)
                    .font(.caption)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(width: 84)
            }
        }
        .padding(.vertical, compact ? 2 : 4)
        .frame(width: compact ? 34 : 88)
        .opacity(dimmed ? 0.35 : 1)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tool.label)
    }
}
