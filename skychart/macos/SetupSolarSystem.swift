// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Setup > Solar System on macOS: the Lazarus page fu_config_solsys laid out
/// as a Mac settings window. Its tabs stay tabs; the Comets and Asteroids
/// tabs' own tabs become a segmented control, as the page's tab controls,
/// so the page can still turn to one itself, as it does after loading
/// asteroid elements. Loads, downloads and deletions run on the page, which
/// writes its messages as before; the window reads them as they come.
struct SolarSystemSetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        TabView(selection: model.choice("PageControl1")) {
            SolarSystemPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page1")) }
                .tag(0)
            PlanetsPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page2")) }
                .tag(1)
            CometsPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page3")) }
                .tag(2)
            AsteroidsPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page4")) }
                .tag(3)
            SpicePage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page5")) }
                .tag(4)
        }
        .padding(16)
        .frame(width: 820, height: 640)
    }
}

/// A group's title, above its rows.
private struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.headline)
            .fixedSize()
    }
}

/// The pages of a tab control as a segmented control. Pages is the page
/// indexes to offer, leaving out tabs the page hides.
private struct PagePicker: View {
    @ObservedObject var model: SetupModel
    let control: String
    let pages: [(index: Int, name: String)]

    var body: some View {
        Picker("", selection: model.choice(control)) {
            ForEach(pages.indices, id: \.self) { position in
                Text(model.label(pages[position].name)).tag(pages[position].index)
            }
        }
        .pickerStyle(SegmentedPickerStyle())
        .labelsHidden()
        .fixedSize()
        .accessibilityIdentifier("setup." + control)
    }
}

/// Positions, Pluto, small satellites and the JPL ephemerides to search.
private struct SolarSystemPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SetupForm {
                SetupRow(model.label("PlaParalaxe")) {
                    SetupSegments(model: model, name: "PlaParalaxe")
                }
                SetupRow("") {
                    VStack(alignment: .leading, spacing: 2) {
                        SetupToggle(model: model, name: "CheckBoxPluto")
                        SetupNote(text: model.label("Label3"))
                            .font(.caption)
                            .padding(.leading, 20)
                    }
                }
                SetupRow("") {
                    SetupToggle(model: model, name: "smallsat")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Divider()
            SectionTitle(text: model.label("GroupBox2"))
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    List(selection: ephemerisSelection) {
                        ForEach(model.items("ListBoxEph").indices, id: \.self) { index in
                            Text("DE" + model.items("ListBoxEph")[index])
                                .tag(index)
                        }
                    }
                    .frame(width: 180, height: 170)
                    .accessibilityIdentifier("setup.ListBoxEph")
                    HStack(spacing: 6) {
                        SetupListButton(model: model, name: "ButtonEphDel", symbol: "minus")
                        SetupListButton(model: model, name: "ButtonEphUp", symbol: "chevron.up")
                        SetupListButton(
                            model: model, name: "ButtonEphDown", symbol: "chevron.down")
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        SetupField(model: model, name: "EditEph", width: 60)
                        SetupButton(model: model, name: "ButtonEphAdd")
                    }
                    SetupButton(model: model, name: "ButtonEphDefault")
                    Spacer().frame(height: 8)
                    SetupButton(
                        model: model, name: "ButtonExtendedEph",
                        title: model.label("ButtonExtendedEph") + "…")
                }
            }
            Spacer()
        }
    }

    private var ephemerisSelection: Binding<Int?> {
        Binding(
            get: {
                let index = model.index("ListBoxEph")
                return index >= 0 ? index : nil
            },
            set: { index in
                if let index = index { model.choice("ListBoxEph").wrappedValue = index }
            })
    }
}

/// How planets are drawn, the Sun's picture, Jupiter's Great Red Spot and
/// the Earth's shadow.
private struct PlanetsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow("") {
                SetupToggle(model: model, name: "PlanetBox")
            }
            SetupRow(model.label("PlanetMode")) {
                SetupPopup(model: model, name: "PlanetMode", maxWidth: 420)
            }
            if model.shown("SunPanel") {
                SetupRow("") {
                    SetupToggle(model: model, name: "SunOnline")
                }
                SetupRow(model.label("Label4")) {
                    SetupPopup(model: model, name: "ComboBox1", maxWidth: 360)
                }
                SetupRow(model.label("Label6")) {
                    SetupPopup(model: model, name: "ComboBox2")
                    Text(model.label("Label8"))
                }
            }
            SetupDivider()
            SetupRow(model.label("Label89")) {
                SetupField(model: model, name: "GRS", width: 70)
                Text("°")
            }
            SetupRow(model.label("Label9")) {
                SetupField(model: model, name: "GRSdrift", width: 70)
                Text("°")
            }
            SetupRow(model.label("Label10")) {
                SetupDayPicker(model: model, name: "GRSJDDate")
            }
            SetupRow("") {
                SetupButton(model: model, name: "BtnDownloadGRS")
            }
            SetupDivider()
            SetupRow("") {
                SetupToggle(model: model, name: "PlanetBox3")
            }
            SetupRow("") {
                SetupToggle(model: model, name: "PlanetBox31")
            }
            SetupRow("") {
                SetupToggle(model: model, name: "TransparentPlanet")
            }
        }
    }
}

/// Showing small bodies on the chart: a check box, the symbol, and how
/// faint, shared by comets and asteroids.
private struct SmallBodyDisplay: View {
    @ObservedObject var model: SetupModel
    let show: String
    let symbol: String
    let fainterLabel: String
    let fainter: String
    let fainterNote: String
    let limitLabel: String
    let limit: String
    var extra: String?

    var body: some View {
        SetupForm {
            SetupRow("") {
                SetupToggle(model: model, name: show)
            }
            if let extra = extra {
                SetupRow("") {
                    SetupToggle(model: model, name: extra)
                }
            }
            SetupRow("") {
                SetupSegments(model: model, name: symbol)
            }
            SetupDivider()
            SetupRow(model.label(fainterLabel)) {
                SetupField(model: model, name: fainter, width: 50)
                Text(model.label(fainterNote))
            }
            SetupRow(model.label(limitLabel)) {
                SetupField(model: model, name: limit, width: 50)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Downloading the latest elements or loading a file, and the page's
/// messages as it does.
private struct ElementsLoad<Options: View>: View {
    @ObservedObject var model: SetupModel
    let downloadLabel: String
    let download: String
    let fileLabel: String
    let file: String
    let load: String
    let messagesLabel: String
    let messages: String
    let options: Options

    init(
        model: SetupModel, downloadLabel: String, download: String, fileLabel: String,
        file: String, load: String, messagesLabel: String, messages: String,
        @ViewBuilder options: () -> Options
    ) {
        self.model = model
        self.downloadLabel = downloadLabel
        self.download = download
        self.fileLabel = fileLabel
        self.file = file
        self.load = load
        self.messagesLabel = messagesLabel
        self.messages = messages
        self.options = options()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SetupForm {
                SetupRow(model.label(downloadLabel)) {
                    if model.shown(download) {
                        SetupButton(model: model, name: download)
                    }
                }
                SetupRow(model.label(fileLabel)) {
                    SetupPathField(model: model, name: file, folders: false, width: 320)
                    SetupButton(model: model, name: load)
                }
                options
            }
            .fixedSize(horizontal: false, vertical: true)
            Text(model.label(messagesLabel))
                .foregroundColor(.secondary)
            SetupMessages(model: model, name: messages)
        }
    }
}

/// One orbital element: its field and, beside it, the name JPL Horizons
/// gives it, which Paste reads.
private struct ElementRow: View {
    @ObservedObject var model: SetupModel
    let label: String
    let field: String
    var width: CGFloat = 120
    var horizons: String?

    var body: some View {
        SetupRow(model.label(label)) {
            SetupField(model: model, name: field, width: width, alignment: .leading)
            if let horizons = horizons {
                Text(model.label(horizons))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

/// The buttons under an element form: load and save one element file,
/// paste elements from JPL Horizons, and add them to the database.
private struct ElementButtons: View {
    @ObservedObject var model: SetupModel
    let load: String
    let save: String
    let paste: String
    let add: String

    var body: some View {
        HStack(spacing: 8) {
            SetupButton(model: model, name: load, title: model.label(load) + "…")
            SetupButton(model: model, name: save, title: model.label(save) + "…")
            SetupButton(model: model, name: paste, title: SolarSystemText.pasteHorizons)
            Spacer()
            SetupButton(model: model, name: add)
        }
    }
}

enum SolarSystemText {
    /// The page's Paste button reads "Past"; its title on macOS.
    static let pasteHorizons = "Paste from JPL Horizons"
}

private struct CometsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PagePicker(
                model: model, control: "ComPageControl",
                pages: [
                    (0, "comsetting"), (1, "comload"), (2, "comdelete"), (3, "Addsinglecom"),
                ])
            switch model.index("ComPageControl") {
            case 1:
                ElementsLoad(
                    model: model, downloadLabel: "Label2", download: "DownloadComet",
                    fileLabel: "TabSheet2", file: "comfile", load: "Loadcom",
                    messagesLabel: "Label232", messages: "MemoCom"
                ) { EmptyView() }
            case 2:
                CometMaintenance(model: model)
            case 3:
                CometElements(model: model)
            default:
                SmallBodyDisplay(
                    model: model, show: "showcom", symbol: "comsymbol",
                    fainterLabel: "Label216", fainter: "commagdiff", fainterNote: "Label231",
                    limitLabel: "Label154", limit: "comlimitmag")
                Spacer()
            }
        }
    }
}

private struct CometMaintenance: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SetupForm {
                SetupRow(model.label("GroupBox16")) {
                    SetupPopup(model: model, name: "comelemlist", maxWidth: 320)
                    SetupButton(model: model, name: "DelCom")
                }
                SetupRow(model.label("GroupBox17")) {
                    Text(model.label("Label239"))
                    SetupButton(model: model, name: "DelComAll")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Text(model.label("Label238"))
                .foregroundColor(.secondary)
            SetupMessages(model: model, name: "DelComMemo")
        }
    }
}

private struct CometElements: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SetupNote(text: model.label("Label241"))
            HStack(alignment: .top, spacing: 24) {
                SetupForm {
                    ElementRow(model: model, label: "Label242", field: "comid")
                    ElementRow(model: model, label: "Label254", field: "comnam", width: 180)
                    ElementRow(model: model, label: "Label243", field: "comh", width: 70)
                    ElementRow(model: model, label: "Label244", field: "comg", width: 70)
                    ElementRow(model: model, label: "Label245", field: "comep")
                    ElementRow(model: model, label: "Label253", field: "comeq", width: 70)
                }
                .fixedSize()
                SetupForm {
                    SetupRow(model.label("Label246")) {
                        DatePart(model: model, field: "comt_y", label: "Label18", width: 50)
                        DatePart(model: model, field: "comt_m", label: "Label19", width: 34)
                        DatePart(model: model, field: "comt_d", label: "Label20", width: 76)
                    }
                    ElementRow(model: model, label: "Label21", field: "comt_jd")
                    ElementRow(model: model, label: "Label251", field: "comq", horizons: "Label22")
                    ElementRow(model: model, label: "Label250", field: "comec", horizons: "Label23")
                    ElementRow(
                        model: model, label: "Label247", field: "comperi", horizons: "Label24")
                    ElementRow(
                        model: model, label: "Label248", field: "comnode", horizons: "Label25")
                    ElementRow(model: model, label: "Label249", field: "comi", horizons: "Label26")
                }
                .fixedSize()
            }
            Spacer()
            ElementButtons(
                model: model, load: "BtnLoadCom", save: "BtnSaveCom", paste: "BtnPastCom",
                add: "AddCom")
        }
    }
}

/// A part of a date typed in its own field, its name after it.
private struct DatePart: View {
    @ObservedObject var model: SetupModel
    let field: String
    let label: String
    let width: CGFloat

    var body: some View {
        SetupField(model: model, name: field, width: width)
        Text(model.label(label))
            .font(.caption)
            .foregroundColor(.secondary)
    }
}

private struct AsteroidsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // The page hides its Data Maintenance tab, the fourth.
            PagePicker(
                model: model, control: "AstPageControl",
                pages: [
                    (0, "astsetting"), (1, "astload"), (2, "astprepare"), (4, "AddsingleAst"),
                ])
            switch model.index("AstPageControl") {
            case 1:
                ElementsLoad(
                    model: model, downloadLabel: "Label1", download: "DownloadAsteroid",
                    fileLabel: "TabSheet4", file: "mpcfile", load: "LoadMPC",
                    messagesLabel: "Label206", messages: "MemoMPC"
                ) {
                    SetupRow("") {
                        SetupToggle(model: model, name: "astappend")
                    }
                    SetupRow(model.label("GroupBox1")) {
                        SetupToggle(model: model, name: "astnumbered")
                    }
                    SetupRow("") {
                        SetupToggle(model: model, name: "aststoperr")
                    }
                    SetupRow("") {
                        SetupToggle(model: model, name: "astlimitbox")
                        SetupField(model: model, name: "astlimit", width: 70)
                        Text(model.label("Label215"))
                    }
                }
            case 2:
                AsteroidPrepare(model: model)
            case 4:
                AsteroidElements(model: model)
            default:
                SmallBodyDisplay(
                    model: model, show: "showast", symbol: "astsymbol",
                    fainterLabel: "Label212", fainter: "astmagdiff", fainterNote: "Label213",
                    limitLabel: "Label203", limit: "astlimitmag", extra: "AstNeo")
                SetupNote(text: model.label("LabelAstInfo1"))
                SetupNote(text: model.label("LabelAsteroidCount"))
                Spacer()
            }
        }
    }
}

private struct AsteroidPrepare: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        let months = model.position("astnummonth")
        let lowest = Double(model.minimum("astnummonth"))
        let range = lowest...max(lowest, Double(model.maximum("astnummonth")))
        VStack(alignment: .leading, spacing: 12) {
            SetupForm {
                SetupRow(model.label("Label7")) {
                    SetupField(model: model, name: "aststrtdate_y", width: 56)
                    SetupField(model: model, name: "aststrtdate_m", width: 36)
                }
                SetupRow(model.label("Label207")) {
                    Text("\(Int(months.wrappedValue))")
                        .frame(width: 30, alignment: .trailing)
                    Stepper(model.label("Label207"), value: months, in: range)
                        .labelsHidden()
                        .accessibilityIdentifier("setup.astnummonth")
                }
                SetupRow("") {
                    if model.shown("AstCompute") {
                        SetupButton(model: model, name: "AstCompute")
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Text(model.label("Label210"))
                .foregroundColor(.secondary)
            SetupMessages(model: model, name: "prepastmemo")
        }
    }
}

private struct AsteroidElements: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SetupNote(text: model.label("Label217"))
            HStack(alignment: .top, spacing: 24) {
                SetupForm {
                    ElementRow(model: model, label: "Label218", field: "astid")
                    ElementRow(model: model, label: "Label230", field: "astnam", width: 180)
                    ElementRow(model: model, label: "Label219", field: "asth", width: 70)
                    ElementRow(model: model, label: "Label220", field: "astg", width: 70)
                    ElementRow(model: model, label: "Label221", field: "astep")
                    ElementRow(model: model, label: "Label229", field: "asteq", width: 70)
                    ElementRow(model: model, label: "Label228", field: "astref")
                }
                .fixedSize()
                SetupForm {
                    ElementRow(model: model, label: "Label222", field: "astma", horizons: "Label11")
                    ElementRow(
                        model: model, label: "Label223", field: "astperi", horizons: "Label13")
                    ElementRow(
                        model: model, label: "Label224", field: "astnode", horizons: "Label14")
                    ElementRow(model: model, label: "Label225", field: "asti", horizons: "Label15")
                    ElementRow(model: model, label: "Label226", field: "astec", horizons: "Label16")
                    ElementRow(model: model, label: "Label227", field: "astax", horizons: "Label17")
                }
                .fixedSize()
            }
            Spacer()
            ElementButtons(
                model: model, load: "BtnLoadAst", save: "BtnSaveAst", paste: "BtnPastAst",
                add: "Addast")
        }
    }
}

/// The SPICE kernels Celeste reads, and downloading one from JPL Horizons.
private struct SpicePage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SectionTitle(text: model.label("LabelTitle"))
                Spacer()
                SetupButton(model: model, name: "ButtonHelp")
            }
            if model.shown("PanelSPKlist") {
                SpiceFiles(model: model)
            } else {
                SetupMessages(model: model, name: "MemoSPK")
                HStack {
                    Spacer()
                    if model.shown("ButtonCancel") {
                        SetupButton(model: model, name: "ButtonCancel")
                    }
                    if model.shown("ButtonReturn") {
                        SetupButton(model: model, name: "ButtonReturn")
                    }
                }
            }
        }
    }
}

/// The page's SPICE list view and its columns: file, SPK id, from, to.
private enum SpiceList {
    static let view = "SPKListView"
    static let columns = [0, 1, 2, 3]
    static let widths: [CGFloat] = [200, 120, 130, 130]
    static let checkWidth: CGFloat = 20
    static let inset: CGFloat = 18
}

private struct SpiceFiles: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        let rows = max(model.rows(SpiceList.view) - 1, 0)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("").frame(width: SpiceList.checkWidth)
                ForEach(SpiceList.columns, id: \.self) { column in
                    Text(model.cell(SpiceList.view, column, 0))
                        .frame(width: SpiceList.widths[column], alignment: .leading)
                }
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            .padding(.horizontal, SpiceList.inset)
            List {
                ForEach(0..<rows, id: \.self) { item in
                    SpiceRow(model: model, item: item)
                }
            }
            .frame(minHeight: 200)
            .accessibilityIdentifier("setup." + SpiceList.view)
            HStack(spacing: 8) {
                SetupToggle(model: model, name: "CheckAllSPK")
                Spacer()
                MenuItemButton(model: model, name: "SPKRefreshAll")
                MenuItemButton(model: model, name: "SPKDeleteExpired")
            }
            Divider()
            SetupForm {
                SetupRow(model.label("LabelObjSpk")) {
                    SetupField(model: model, name: "SPKobject", width: 180, alignment: .leading)
                }
                SetupRow(model.label("LabelDate1")) {
                    SetupDayPicker(model: model, name: "DateEdit1")
                }
                SetupRow(model.label("LabelDate2")) {
                    SetupField(model: model, name: "NumDays", width: 50)
                    Stepper(
                        model.label("LabelDate2"),
                        onIncrement: { step(1) },
                        onDecrement: { step(-1) }
                    )
                    .labelsHidden()
                    .accessibilityIdentifier("setup.NumDays.stepper")
                    Spacer().frame(width: 16)
                    SetupButton(model: model, name: "ButtonDownloadSpk")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            let message = model.label("Labelmsgspk")
            if !message.isEmpty {
                SetupNote(text: message)
            }
        }
    }

    /// Days, kept within the page's 1 to 365.
    private func step(_ by: Int) {
        let days = Int(model.text("NumDays")) ?? 1
        model.commit("NumDays", String(min(max(days + by, 1), 365)))
    }
}

/// A SPICE file: whether Celeste reads it, and its context menu, the
/// page's, opened at its item.
private struct SpiceRow: View {
    @ObservedObject var model: SetupModel
    let item: Int

    var body: some View {
        let row = item + 1
        HStack(spacing: 12) {
            SetupNSButton(
                title: "", identifier: "setup.\(SpiceList.view).\(item)", checkbox: true,
                isOn: model.item(SpiceList.view, item).wrappedValue, enabled: true
            ) { model.item(SpiceList.view, item).wrappedValue = $0 }
            .frame(width: SpiceList.checkWidth)
            ForEach(SpiceList.columns, id: \.self) { column in
                Text(model.cell(SpiceList.view, column, row))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundColor(column == 0 ? .primary : .secondary)
                    .frame(width: SpiceList.widths[column], alignment: .leading)
            }
        }
        .contextMenu {
            Button(SpiceMenu.title(model.label("SPKrefresh"))) {
                model.popup(SpiceList.view, row)
                model.press("SPKrefresh")
            }
            Button(SpiceMenu.title(model.label("SPKdelete"))) {
                model.popup(SpiceList.view, row)
                model.press("SPKdelete")
            }
        }
    }
}

enum SpiceMenu {
    /// The page names its menu items for the file it last opened them at,
    /// "Delete jupiter.bsp"; a row's menu acts on its own file, so the
    /// file's name is left off.
    static func title(_ caption: String) -> String {
        guard caption.hasSuffix(".bsp"), let space = caption.range(of: " ", options: .backwards)
        else { return caption }
        return String(caption[..<space.lowerBound])
    }
}

/// A button for one of the page's menu items.
private struct MenuItemButton: View {
    @ObservedObject var model: SetupModel
    let name: String

    var body: some View {
        Button(model.label(name)) {
            model.press(name)
        }
        .accessibilityIdentifier("setup." + name)
    }
}
