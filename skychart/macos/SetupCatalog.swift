// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Setup > Catalog on macOS: the Lazarus page fu_config_catalog laid out as a
/// Mac settings window. Its grids become lists with a row per catalog or
/// object; a click on a row's control clicks the grid's cell, so the page
/// toggles, chooses files and downloads as it does for a click. The Other
/// software and Obsolete stars tabs are left out on macOS.
struct CatalogSetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        TabView {
            CatalogListsPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page1")) }
            VOCatalogPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page1a")) }
            UserObjectsPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page1b")) }
        }
        .padding(16)
        .frame(width: 880, height: 600)
    }
}

/// The page's catalog grids, one per kind of object, in the order of the
/// page's tabs, and their columns.
enum CatalogGrid {
    static let grids = [
        "CatalogGridStar", "CatalogGridVar", "CatalogGridDbl", "CatalogGridNeb",
        "CatalogGridLin",
    ]
    static let tabs = [
        "TabSheetGcatStar", "TabSheetGcatVar", "TabSheetGcatDbl", "TabSheetGcatNeb",
        "TabSheetGcatLin",
    ]
    static let state = 0
    static let name = 1
    static let minimum = 2
    static let maximum = 3
    static let path = 4
    static let choose = 5
    static let color = 6
    static let refresh = 7
    static let shortName = 11
    /// The page's state values, cycled by a click: off, on, search only.
    static let off = "0"
    static let on = "1"
    static let searchOnly = "2"
}

/// How far a list's rows sit in from its edges, so headers above line up.
private let listInset: CGFloat = 18

/// A grid's rows after its title row, for a list.
@MainActor
private func dataRows(_ model: SetupModel, _ grid: String) -> [Int] {
    let count = model.rows(grid)
    return count > 1 ? Array(1..<count) : []
}

/// A grid's selected row, as a list's selection; the title row is none.
@MainActor
private func selection(_ model: SetupModel, _ grid: String) -> Binding<Int?> {
    Binding(
        get: {
            let row = model.index(grid)
            return row >= 1 ? row : nil
        },
        set: { row in
            if let row = row { model.choice(grid).wrappedValue = row }
        })
}

/// A column title, from the grid's own columns, which start after its
/// fixed column.
@MainActor
private func title(_ model: SetupModel, _ grid: String, _ column: Int) -> String {
    let titles = model.items(grid)
    return column >= 1 && column <= titles.count ? titles[column - 1] : ""
}

/// The main tab: the catalogs of one kind of object at a time, their state,
/// fields of vision, files, colors and downloads.
private struct CatalogListsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        let kind = max(0, min(model.index("PageControlGCat"), CatalogGrid.grids.count - 1))
        let grid = CatalogGrid.grids[kind]
        VStack(alignment: .leading, spacing: 10) {
            Picker("", selection: model.choice("PageControlGCat")) {
                ForEach(CatalogGrid.tabs.indices, id: \.self) { index in
                    Text(model.label(CatalogGrid.tabs[index])).tag(index)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .labelsHidden()
            .fixedSize()
            CatalogHeader(model: model, grid: grid)
            List(selection: selection(model, grid)) {
                ForEach(dataRows(model, grid), id: \.self) { row in
                    CatalogRow(model: model, grid: grid, row: row)
                        .tag(row)
                }
            }
            .frame(minHeight: 300)
            HStack(spacing: 8) {
                ListButton(model: model, name: "addcat", symbol: "plus")
                ListButton(model: model, name: "delcat", symbol: "minus")
                ListButton(model: model, name: "Button2", symbol: "chevron.up")
                ListButton(model: model, name: "Button3", symbol: "chevron.down")
                Spacer()
                SetupButton(
                    model: model, name: "ButtonInstallCat2",
                    title: model.label("ButtonInstallCat2") + "…")
            }
            HStack(spacing: 8) {
                SetupNote(text: model.label("Label37"))
                SetupButton(model: model, name: "CatgenButton")
            }
        }
    }
}

private struct CatalogHeader: View {
    @ObservedObject var model: SetupModel
    let grid: String

    var body: some View {
        HStack(spacing: 12) {
            Text("").frame(width: 130)
            Text(title(model, grid, CatalogGrid.name))
                .frame(width: 220, alignment: .leading)
            Text(title(model, grid, CatalogGrid.minimum))
                .frame(width: 64, alignment: .leading)
            Text(title(model, grid, CatalogGrid.maximum))
                .frame(width: 64, alignment: .leading)
            Text(title(model, grid, CatalogGrid.path))
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(title(model, grid, CatalogGrid.color))
                .frame(width: 44, alignment: .leading)
            Text("").frame(width: 24)
        }
        .font(.subheadline)
        .foregroundColor(.secondary)
        .padding(.horizontal, listInset)
    }
}

/// One catalog: its state, name, fields of vision, file, color and download.
private struct CatalogRow: View {
    @ObservedObject var model: SetupModel
    let grid: String
    let row: Int

    var body: some View {
        let shortName = model.cell(grid, CatalogGrid.shortName, row)
        let name = model.cell(grid, CatalogGrid.name, row)
        // Rows without a header file's short name are Celeste's own
        // catalogs: on or off, with a fixed file.
        let builtIn = shortName.isEmpty
        let path = model.cell(grid, CatalogGrid.path, row)
        let color = model.cell(grid, CatalogGrid.color, row)
        HStack(spacing: 12) {
            CatalogStatePicker(model: model, grid: grid, row: row, builtIn: builtIn)
                .frame(width: 130, alignment: .leading)
            Text(name.isEmpty ? shortName : name)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: 220, alignment: .leading)
                .help(name.isEmpty ? shortName : name)
            FieldPicker(model: model, grid: grid, column: CatalogGrid.minimum, row: row)
                .frame(width: 64, alignment: .leading)
            FieldPicker(model: model, grid: grid, column: CatalogGrid.maximum, row: row)
                .frame(width: 64, alignment: .leading)
            HStack(spacing: 6) {
                Text(path)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundColor(.secondary)
                    .help(path)
                Spacer(minLength: 0)
                if !builtIn {
                    Button("Choose…") {
                        model.pressCell(grid, CatalogGrid.choose, row)
                    }
                    .fixedSize()
                } else if name == "Gaia Catalog" {
                    FolderButton { model.setCell(grid, CatalogGrid.path, row, $0) }
                        .fixedSize()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Group {
                if color != "N" {
                    ColorSwatch(value: color) {
                        model.pressCell(grid, CatalogGrid.color, row)
                    }
                    .help(title(model, grid, CatalogGrid.color))
                } else {
                    Text("")
                }
            }
            .frame(width: 44, alignment: .leading)
            Group {
                if model.cell(grid, CatalogGrid.refresh, row) == "1" {
                    Button {
                        model.pressCell(grid, CatalogGrid.refresh, row)
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(BorderlessButtonStyle())
                    .help(title(model, grid, CatalogGrid.refresh))
                } else {
                    Text("")
                }
            }
            .frame(width: 24)
        }
        .padding(.vertical, 2)
    }
}

/// On, off or search only. The page changes the state a click at a time,
/// and keeps a catalog off whose files are missing, so a choice clicks the
/// cell until it shows the state chosen, at most once round the cycle.
private struct CatalogStatePicker: View {
    @ObservedObject var model: SetupModel
    let grid: String
    let row: Int
    let builtIn: Bool

    var body: some View {
        let states =
            builtIn
            ? [CatalogGrid.on, CatalogGrid.off]
            : [CatalogGrid.on, CatalogGrid.searchOnly, CatalogGrid.off]
        let current = Binding<String>(
            get: { model.cell(grid, CatalogGrid.state, row) },
            set: { wanted in
                for _ in 0..<3 where model.cell(grid, CatalogGrid.state, row) != wanted {
                    model.pressCell(grid, CatalogGrid.state, row)
                }
            })
        Picker("", selection: current) {
            ForEach(states, id: \.self) { state in
                Text(stateLabel(state)).tag(state)
            }
        }
        .labelsHidden()
        .accessibilityIdentifier("setup.\(grid).state.\(row)")
    }

    private func stateLabel(_ state: String) -> String {
        switch state {
        case CatalogGrid.on: return model.label("Label8")
        case CatalogGrid.searchOnly: return model.label("Label10")
        default: return model.label("Label9")
        }
    }
}

/// A field of vision number, 0 to 10. The pop-up shows the number; its
/// menu and help give each field's range as the page lists them (fw0 to
/// fw10, "3: 2.0 - 5.0").
private struct FieldPicker: View {
    @ObservedObject var model: SetupModel
    let grid: String
    let column: Int
    let row: Int

    var body: some View {
        let current = Int(model.cell(grid, column, row).trimmingCharacters(in: .whitespaces)) ?? 0
        let value = Binding<Int>(
            get: { current },
            set: { model.setCell(grid, column, row, String($0)) })
        Menu {
            Picker("", selection: value) {
                ForEach(0...10, id: \.self) { field in
                    Text(fieldLabel(field)).tag(field)
                }
            }
            .pickerStyle(InlinePickerStyle())
            .labelsHidden()
        } label: {
            Text(String(current))
        }
        .help(fieldLabel(current))
    }

    private func fieldLabel(_ field: Int) -> String {
        let caption = model.text("fw\(field)")
        guard let colon = caption.firstIndex(of: ":") else { return String(field) }
        let range = caption[caption.index(after: colon)...]
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: " - ", with: "–")
        return range.isEmpty ? String(field) : "\(field)   \(range)°"
    }
}

/// A folder chosen in an open panel.
private struct FolderButton: View {
    let chosen: (String) -> Void

    var body: some View {
        Button("Choose…") {
            let panel = NSOpenPanel()
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.allowsMultipleSelection = false
            if panel.runModal() == .OK, let url = panel.url { chosen(url.path) }
        }
    }
}

/// A grid's color cell, a TColor number (blue, green, red from the high
/// byte down), or empty for the catalog's own colors.
private struct ColorSwatch: View {
    let value: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 3)
                    .fill(swatch ?? Color.clear)
                RoundedRectangle(cornerRadius: 3)
                    .stroke(Color.secondary, lineWidth: 1)
                if swatch == nil {
                    Image(systemName: "paintpalette")
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: 32, height: 18)
        }
        .buttonStyle(BorderlessButtonStyle())
    }

    private var swatch: Color? {
        guard let number = Int(value.trimmingCharacters(in: .whitespaces)) else { return nil }
        return Color(
            red: Double(number & 0xFF) / 255, green: Double((number >> 8) & 0xFF) / 255,
            blue: Double((number >> 16) & 0xFF) / 255)
    }
}

/// A small button beside a list, such as + and −, that presses the page's
/// button and shows its caption as help.
private struct ListButton: View {
    @ObservedObject var model: SetupModel
    let name: String
    let symbol: String

    var body: some View {
        Button {
            model.press(name)
        } label: {
            Image(systemName: symbol)
                .frame(width: 16, height: 16)
        }
        .disabled(!model.enabled(name))
        .help(model.label(name))
        .accessibilityIdentifier("setup." + name)
    }
}

/// A text cell, handed to the page when editing ends.
private struct CellField: View {
    @ObservedObject var model: SetupModel
    let grid: String
    let column: Int
    let row: Int
    var alignment: TextAlignment = .leading

    var body: some View {
        let key = "\(grid):\(column):\(row)"
        TextField(
            "",
            text: Binding(
                get: { model.drafts[key] ?? model.cell(grid, column, row) },
                set: { model.drafts[key] = $0 }),
            onEditingChanged: { editing in
                if !editing { commit(key) }
            },
            onCommit: { commit(key) }
        )
        .labelsHidden()
        .multilineTextAlignment(alignment)
    }

    private func commit(_ key: String) {
        guard let value = model.drafts.removeValue(forKey: key) else { return }
        model.setCell(grid, column, row, value)
    }
}

/// A grid's on/off cell, toggled by a click on the cell.
private struct CellCheck: View {
    @ObservedObject var model: SetupModel
    let grid: String
    let row: Int

    var body: some View {
        SetupNSButton(
            title: "", identifier: "setup.\(grid).active.\(row)", checkbox: true,
            isOn: model.cell(grid, 0, row) == "1", enabled: true
        ) { _ in model.pressCell(grid, 0, row) }
        .fixedSize()
    }
}

/// Virtual Observatory catalogs: each downloaded table, shown or not, with
/// its file and a download of the latest data.
private struct VOCatalogPage: View {
    @ObservedObject var model: SetupModel
    private let grid = "StringGrid4"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SetupForm {
                SetupRow(model.label("Label4")) {
                    SetupField(model: model, name: "maxrows", width: 80)
                }
            }
            .frame(height: 24)
            HStack(spacing: 12) {
                Text("").frame(width: 24)
                Text(title(model, grid, 1)).frame(width: 260, alignment: .leading)
                Text(title(model, grid, 2)).frame(maxWidth: .infinity, alignment: .leading)
                Text("").frame(width: 24)
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            .padding(.horizontal, listInset)
            List(selection: selection(model, grid)) {
                ForEach(dataRows(model, grid), id: \.self) { row in
                    HStack(spacing: 12) {
                        CellCheck(model: model, grid: grid, row: row)
                            .frame(width: 24)
                        Text(model.cell(grid, 1, row))
                            .lineLimit(1)
                            .frame(width: 260, alignment: .leading)
                        Text(model.cell(grid, 2, row))
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Group {
                            if model.cell(grid, 3, row) == "1" {
                                Button {
                                    model.pressCell(grid, 3, row)
                                } label: {
                                    Image(systemName: "arrow.clockwise")
                                }
                                .buttonStyle(BorderlessButtonStyle())
                                .help(title(model, grid, 3))
                            } else {
                                Text("")
                            }
                        }
                        .frame(width: 24)
                    }
                    .tag(row)
                }
            }
            .frame(minHeight: 300)
            HStack(spacing: 8) {
                ListButton(model: model, name: "Button5", symbol: "plus")
                ListButton(model: model, name: "Button6", symbol: "minus")
                SetupButton(model: model, name: "Button7")
                Spacer()
                SetupButton(model: model, name: "Button1")
                SetupPopup(model: model, name: "ComboBox1", maxWidth: 200)
            }
            let download = model.label("LabelDownload")
            if !download.isEmpty && download != "LabelDownload" {
                SetupNote(text: download)
            }
        }
    }
}

/// Objects of the user's own, each with its type, place, magnitude, size,
/// color and comment.
private struct UserObjectsPage: View {
    @ObservedObject var model: SetupModel
    private let grid = "StringGrid1"
    /// Columns after the on/off one: width and alignment.
    private let columns: [(Int, CGFloat, TextAlignment)] = [
        (2, 130, .leading), (3, 80, .trailing), (4, 80, .trailing), (5, 50, .trailing),
        (6, 80, .trailing),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("").frame(width: 24)
                Text(title(model, grid, 1)).frame(width: 120, alignment: .leading)
                ForEach(columns.indices, id: \.self) { index in
                    Text(title(model, grid, columns[index].0))
                        .frame(width: columns[index].1, alignment: .leading)
                }
                Text(title(model, grid, 7)).frame(width: 40, alignment: .leading)
                Text(title(model, grid, 8)).frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            .padding(.horizontal, listInset)
            List(selection: selection(model, grid)) {
                ForEach(dataRows(model, grid), id: \.self) { row in
                    HStack(spacing: 8) {
                        CellCheck(model: model, grid: grid, row: row)
                            .frame(width: 24)
                        TypePicker(model: model, grid: grid, row: row)
                            .frame(width: 120)
                        ForEach(columns.indices, id: \.self) { index in
                            CellField(
                                model: model, grid: grid, column: columns[index].0, row: row,
                                alignment: columns[index].2
                            )
                            .frame(width: columns[index].1)
                        }
                        ColorSwatch(value: model.cell(grid, 7, row)) {
                            model.pressCell(grid, 7, row)
                        }
                        .frame(width: 40, alignment: .leading)
                        CellField(model: model, grid: grid, column: 8, row: row)
                            .frame(maxWidth: .infinity)
                    }
                    .tag(row)
                }
            }
            .frame(minHeight: 340)
            HStack(spacing: 8) {
                ListButton(model: model, name: "addobj", symbol: "plus")
                ListButton(model: model, name: "delobj", symbol: "minus")
                Spacer()
                SetupButton(model: model, name: "Button9", title: model.label("Button9") + "…")
                SetupButton(model: model, name: "Button8")
            }
        }
    }
}

/// An object's type, from the type column's pick list.
private struct TypePicker: View {
    @ObservedObject var model: SetupModel
    let grid: String
    let row: Int

    var body: some View {
        let types = model.pickList(grid, 1)
        let value = Binding<String>(
            get: { model.cell(grid, 1, row) },
            set: { model.setCell(grid, 1, row, $0) })
        Picker("", selection: value) {
            ForEach(types, id: \.self) { type in
                Text(type).tag(type)
            }
        }
        .labelsHidden()
    }
}
