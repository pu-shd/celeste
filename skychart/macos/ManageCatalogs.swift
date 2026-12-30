// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Update > Manage Object Catalog on macOS, over the Lazarus window
/// pu_updcatalog (cu_updcatalog_native.pas). A sidebar picks the kind of
/// catalog; each catalog's row says what it is and offers Install, Update or
/// Remove…, with an info button for its versions and web page. Install and
/// Update start at once, and the bar at the bottom shows their progress and
/// can stop them; Remove… asks first, as it deletes files. There is no Close
/// button (the window closes as other Mac windows do) and no Open Catalog
/// Setup button (Chart > Catalog opens it). The window is read twice a
/// second, as downloads progress and catalogs change state.
struct ManageCatalogs: View {
    @ObservedObject var model: SetupModel

    static let grid = "NativeCatalogs"
    static let kinds = 7

    var body: some View {
        let catalogs = Catalog.all(model)
        HStack(spacing: 0) {
            sidebar(catalogs)
                .frame(width: 200)
            Divider()
            VStack(spacing: 0) {
                header
                Divider()
                list(catalogs.filter { $0.kind == kind })
                if busy {
                    Divider()
                    ProgressFooter(model: model)
                }
            }
        }
        .frame(width: 860, height: 540)
    }

    /// The kind the sidebar shows. View state lives on the model, as the
    /// build VM's toolchain cannot expand @State.
    private var kind: Int { Int(model.numbers["catalogs.kind"] ?? 0) }

    private var busy: Bool {
        model.checked("NativeBusy").wrappedValue || model.shown("PanelDownload")
    }

    private func kindName(_ index: Int) -> String {
        var name = SetupModel.plain(model.text("Kind\(index)"))
        // The Lazarus tab marks a kind with an update by a leading star.
        if name.hasPrefix("* ") { name.removeFirst(2) }
        return name
    }

    private func sidebar(_ catalogs: [Catalog]) -> some View {
        List {
            ForEach(0..<ManageCatalogs.kinds, id: \.self) { index in
                let updates = catalogs.filter { $0.kind == index && $0.state == .update }.count
                Button {
                    model.numbers["catalogs.kind"] = Double(index)
                } label: {
                    HStack {
                        Text(kindName(index))
                        Spacer(minLength: 4)
                        if updates > 0 {
                            Text("\(updates)")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(Color.accentColor))
                                .help("Updates available")
                        }
                    }
                    .contentShape(Rectangle())
                    .padding(.vertical, 3)
                    .padding(.horizontal, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(kind == index ? Color.accentColor.opacity(0.18) : Color.clear))
                }
                .buttonStyle(PlainButtonStyle())
                .background(ViewMarker(identifier: "catalogs.kind.\(index)"))
                .accessibilityIdentifier("catalogs.kind.\(index)")
            }
        }
        .listStyle(SidebarListStyle())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(kindName(kind))
                .font(.title3.weight(.semibold))
            Text(SetupModel.plain(model.text("KindNote\(kind)")))
                .font(.callout)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func list(_ catalogs: [Catalog]) -> some View {
        Group {
            if catalogs.isEmpty {
                VStack {
                    Spacer()
                    Text("No catalogs are offered here.")
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                List {
                    ForEach(catalogs) { catalog in
                        CatalogItemRow(model: model, catalog: catalog, busy: busy)
                    }
                }
                .listStyle(InsetListStyle())
            }
        }
    }
}

/// A catalog in the hidden NativeCatalogs grid.
struct Catalog: Identifiable {
    enum State: String {
        case install, installed, update, prerequisite
    }

    let id: Int
    let kind: Int
    let name: String
    let description: String
    let size: String
    let state: State
    let version: String
    let installedVersion: String
    let prerequisite: String
    let webPage: String
    let removeQuestion: String
    let removeNote: String

    @MainActor static func all(_ model: SetupModel) -> [Catalog] {
        let grid = ManageCatalogs.grid
        let rows = model.rows(grid)
        guard rows > 1 else { return [] }
        return (1..<rows).map { row in
            Catalog(
                id: row,
                kind: Int(model.cell(grid, 0, row)) ?? 0,
                name: model.cell(grid, 1, row),
                description: model.cell(grid, 2, row),
                size: model.cell(grid, 3, row),
                state: State(rawValue: model.cell(grid, 4, row)) ?? .install,
                version: model.cell(grid, 5, row),
                installedVersion: model.cell(grid, 6, row),
                prerequisite: model.cell(grid, 7, row),
                webPage: model.cell(grid, 8, row),
                removeQuestion: model.cell(grid, 9, row),
                removeNote: model.cell(grid, 10, row))
        }
    }
}

/// One catalog: its name and description, size, action and info.
private struct CatalogItemRow: View {
    @ObservedObject var model: SetupModel
    let catalog: Catalog
    let busy: Bool

    /// Whether the info popover shows, kept on the model (no @State).
    private var showingInfo: Binding<Bool> {
        let key = "catalogs.info.\(catalog.name)"
        return Binding(
            get: { model.numbers[key] != nil },
            set: { model.numbers[key] = $0 ? 1 : nil })
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(catalog.name)
                    .fontWeight(.semibold)
                Text(catalog.description)
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .help(catalog.description)
                if catalog.state == .prerequisite {
                    Text("Install “\(catalog.prerequisite)” first.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(catalog.size)
                .font(.callout.monospacedDigit())
                .foregroundColor(.secondary)
                .frame(width: 64, alignment: .trailing)
            action
                .frame(width: 200, alignment: .trailing)
            Button {
                showingInfo.wrappedValue.toggle()
            } label: {
                Image(systemName: "info.circle")
            }
            .buttonStyle(BorderlessButtonStyle())
            .help("Show Info")
            .accessibilityIdentifier("catalogs.info.\(catalog.name)")
            .popover(isPresented: showingInfo, arrowEdge: .trailing) {
                CatalogInfo(catalog: catalog)
            }
        }
        .padding(.vertical, 4)
        .contextMenu { menu }
    }

    /// The row's action, as a Mac push button: Install, Update, or Remove…
    /// beside the installed mark.
    @ViewBuilder private var action: some View {
        switch catalog.state {
        case .install, .prerequisite:
            push("Install", "install", enabled: catalog.state == .install) { run("NativeInstall") }
        case .update:
            push("Update", "update", enabled: true) { run("NativeInstall") }
        case .installed:
            HStack(spacing: 8) {
                Label("Installed", systemImage: "checkmark.circle.fill")
                    .labelStyle(InstalledLabelStyle())
                    .fixedSize()
                push("Remove…", "remove", enabled: true) { confirmRemove() }
            }
        }
    }

    private func push(
        _ title: String, _ kind: String, enabled: Bool, _ action: @escaping () -> Void
    )
        -> some View
    {
        SetupNSButton(
            title: title, identifier: "catalogs.\(kind).\(catalog.name)", checkbox: false,
            isOn: false, enabled: enabled && !busy
        ) { _ in action() }
        .fixedSize()
    }

    @ViewBuilder private var menu: some View {
        switch catalog.state {
        case .install:
            Button("Install") { run("NativeInstall") }.disabled(busy)
        case .update:
            Button("Update") { run("NativeInstall") }.disabled(busy)
            Button("Remove…") { confirmRemove() }.disabled(busy)
        case .installed:
            Button("Remove…") { confirmRemove() }.disabled(busy)
        case .prerequisite:
            EmptyView()
        }
        Button("Show Info") { showingInfo.wrappedValue = true }
        if let url = URL(string: catalog.webPage), !catalog.webPage.isEmpty {
            Button("Open Web Page") { NSWorkspace.shared.open(url) }
        }
    }

    private func run(_ button: String) {
        model.commit("NativeTarget", String(catalog.id))
        model.press(button)
    }

    /// Remove deletes files, so it asks first in a sheet on this window (not
    /// whichever window is key), with Remove marked as destructive and
    /// Cancel to back out.
    private func confirmRemove() {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = catalog.removeQuestion
        alert.informativeText = catalog.removeNote
        let remove = alert.addButton(withTitle: "Remove")
        remove.hasDestructiveAction = true
        alert.addButton(withTitle: "Cancel")
        let id = catalog.id
        let model = self.model
        let finish: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .alertFirstButtonReturn else { return }
            model.commit("NativeTarget", String(id))
            model.press("NativeRemove")
        }
        if let window = model.host?.window {
            alert.beginSheetModal(for: window, completionHandler: finish)
        } else {
            finish(alert.runModal())
        }
    }
}

/// The installed mark: a green check and the word, in the row's small text.
private struct InstalledLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.foregroundColor(.green)
            configuration.title
        }
        .font(.callout)
        .foregroundColor(.secondary)
    }
}

/// The info popover: what the catalog is, its versions, what it needs, and
/// a link to its source.
private struct CatalogInfo: View {
    let catalog: Catalog

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(catalog.name)
                .font(.headline)
            Text(catalog.description)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 4) {
                detail("Size", catalog.size)
                detail("Available version", catalog.version)
                if !catalog.installedVersion.isEmpty {
                    detail("Installed version", catalog.installedVersion)
                }
                if !catalog.prerequisite.isEmpty {
                    detail("Requires", catalog.prerequisite)
                }
            }
            if let url = URL(string: catalog.webPage), !catalog.webPage.isEmpty {
                Link("Open Web Page", destination: url)
                    .accessibilityIdentifier("catalogs.webpage.\(catalog.name)")
            }
        }
        .padding(16)
        .frame(width: 320, alignment: .leading)
    }

    private func detail(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .leading)
            Text(value.isEmpty ? "—" : value)
        }
        .font(.callout)
    }
}

/// The bar shown while a catalog installs or is removed: what is happening,
/// how far it has got, and Stop while a download can be stopped.
private struct ProgressFooter: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        HStack(spacing: 12) {
            if model.shown("ProgressBar1") && model.maximum("ProgressBar1") > 0 {
                ProgressView(
                    value: model.position("ProgressBar1").wrappedValue,
                    total: Double(model.maximum("ProgressBar1"))
                )
                .frame(width: 160)
            } else {
                ProgressView()
                    .controlSize(.small)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(SetupModel.plain(model.text("LabelAction")))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(SetupModel.plain(model.text("LabelProgress")))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if model.shown("ButtonAbort") {
                Button("Stop") { model.press("ButtonAbort") }
                    .accessibilityIdentifier("catalogs.stop")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .accessibilityIdentifier("catalogs.progress")
    }
}

/// An empty view named identifier, behind a SwiftUI control, so tests can
/// find the control's place in the window. Clicks pass through it.
private struct ViewMarker: NSViewRepresentable {
    let identifier: String

    final class Marker: NSView {
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }

    func makeNSView(context: Context) -> NSView {
        let view = Marker()
        view.identifier = NSUserInterfaceItemIdentifier(identifier)
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        view.identifier = NSUserInterfaceItemIdentifier(identifier)
    }
}
