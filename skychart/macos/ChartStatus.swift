// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// The chart in front, as its menu bar panel shows it.
@MainActor
final class ChartStatusModel: ObservableObject {
    @Published var title = ""
    @Published var lines: [String] = []
}

/// A menu bar icon whose panel shows the chart in front's details: its
/// coordinates and projection, date and time, limiting magnitude and field
/// of view. Settings > Appearance turns it on; as text in the menu bar the
/// same details crowded the menus.
@MainActor
@objc(CDCChartStatus)
final class ChartStatus: NSObject {
    @objc static let shared = ChartStatus()

    private let model = ChartStatusModel()
    private var item: NSStatusItem?
    private lazy var popover: NSPopover = {
        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(
            rootView: ChartStatusPanel(model: model))
        return popover
    }()

    @objc var isShown: Bool { item != nil }

    @objc var isPanelShown: Bool { popover.isShown }

    /// What the panel shows, for the e2e driver.
    @objc var detailTitle: String { model.title }

    @objc var detailLines: [String] { model.lines }

    @objc func setShown(_ shown: Bool) {
        if shown, item == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            if let button = item.button {
                button.image = NSImage(
                    systemSymbolName: "scope", accessibilityDescription: "Chart Details")
                button.toolTip = "Chart Details"
                button.target = self
                button.action = #selector(togglePanel(_:))
                button.identifier = NSUserInterfaceItemIdentifier("chartStatus.button")
            }
            self.item = item
        } else if !shown, let item = item {
            popover.performClose(nil)
            NSStatusBar.system.removeStatusItem(item)
            self.item = nil
        }
    }

    /// The chart's name and its details, one per line.
    @objc(updateTitle:details:) func update(title: String, details: String) {
        model.title = title
        model.lines =
            details
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    @objc func togglePanel(_ sender: Any?) {
        if popover.isShown {
            popover.performClose(sender)
        } else if let button = item?.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
}

/// One detail: a label and its value when the line names one, as in
/// "FOV:+60°00'00"", or the line alone, as a date or a projection.
struct ChartDetail: Equatable {
    let label: String
    let value: String

    init(_ line: String) {
        // A label is words only: "12:00:00" in a date is not one.
        let labelEnd = line.firstIndex { $0 == ":" || $0 == "=" }
        if let end = labelEnd,
            !line[..<end].isEmpty,
            line[..<end].allSatisfy({ $0.isLetter || $0 == " " || $0 == "." })
        {
            label = String(line[..<end]).trimmingCharacters(in: .whitespaces)
            value = String(line[line.index(after: end)...]).trimmingCharacters(in: .whitespaces)
        } else {
            label = ""
            value = line
        }
    }
}

private struct ChartStatusPanel: View {
    @ObservedObject var model: ChartStatusModel

    private var details: [ChartDetail] { model.lines.map(ChartDetail.init) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(model.title.isEmpty ? "No Chart" : model.title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(details.indices, id: \.self) { index in
                row(details[index])
            }
        }
        .padding(14)
        .frame(minWidth: 240, alignment: .leading)
        .fixedSize()
    }

    private func row(_ detail: ChartDetail) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if !detail.label.isEmpty {
                Text(detail.label)
                    .foregroundColor(.secondary)
            }
            Text(detail.value)
        }
        .accessibilityElement(children: .combine)
    }
}
