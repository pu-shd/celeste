// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Setup > Display on macOS: the Lazarus page fu_config_display laid out as a
/// Mac settings window. Its ten tabs become a sidebar, bound to the page's
/// tab control so the window opens at the page Celeste asks for. Colors are
/// the page's swatches: a click opens the page's color dialog.
struct DisplaySetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        HStack(spacing: 0) {
            List(selection: section) {
                ForEach(DisplayPage.all.indices, id: \.self) { index in
                    Label(
                        model.label(DisplayPage.all[index].name),
                        systemImage: DisplayPage.all[index].symbol
                    )
                    .tag(index)
                }
            }
            .listStyle(SidebarListStyle())
            .frame(width: 210)
            .accessibilityIdentifier("setup.PageControl1")
            Divider()
            ScrollView {
                page
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .frame(minWidth: 0, maxWidth: .infinity)
        }
        .frame(width: 920, height: 640)
    }

    private var section: Binding<Int?> {
        Binding(
            get: {
                let index = model.index("PageControl1")
                return index >= 0 ? index : nil
            },
            set: { index in
                if let index = index { model.choice("PageControl1").wrappedValue = index }
            })
    }

    @ViewBuilder private var page: some View {
        switch model.index("PageControl1") {
        case 1: ColourPage(model: model)
        case 2: DeepSkyColourPage(model: model)
        case 3: SkyColourPage(model: model)
        case 4: GridsPage(model: model)
        case 5: LinesPage(model: model)
        case 6: LabelsPage(model: model)
        case 7: FontsPage(model: model)
        case 8:
            FinderPage(
                model: model, grid: "Circlegrid", title: "Label307", last: 5,
                compute: "ButtonComputeCircle",
                toggles: ["CenterMark1", "CheckBox1", "CheckBox3", "CheckBox7"])
        case 9:
            FinderPage(
                model: model, grid: "RectangleGrid", title: "Label308", last: 6,
                compute: "ButtonComputeRectangle",
                toggles: ["CenterMark2", "CheckBox2", "CheckBox4", "cbAltAzMark"],
                note: "Label16")
        default: StarsPage(model: model)
        }
    }
}

/// The page's tabs, in order, and their sidebar symbols.
enum DisplayPage {
    static let all: [(name: String, symbol: String)] = [
        ("PageDisplay", "star"),
        ("PageColour", "paintpalette"),
        ("PageDSOColour", "circle.grid.cross"),
        ("PageSkyColour", "sun.haze"),
        ("PageGrid", "grid"),
        ("PageLines", "scribble"),
        ("PageLabel", "textformat"),
        ("PageFont", "textformat.size"),
        ("PageCircle", "circle"),
        ("PageRectangle", "rectangle"),
    ]
}

/// A group's title, above its rows.
private struct GroupTitle: View {
    let text: String

    var body: some View {
        Text(text.trimmingCharacters(in: .whitespaces))
            .font(.headline)
            .fixedSize()
            .padding(.top, 6)
    }
}

/// A slider for the page's track bar, over its range.
private struct TrackSlider: View {
    @ObservedObject var model: SetupModel
    let name: String
    var width: CGFloat = 240

    var body: some View {
        let low = Double(model.minimum(name))
        let high = max(low + 1, Double(model.maximum(name)))
        Slider(value: model.position(name), in: low...high)
            .frame(width: width)
            .disabled(!model.enabled(name))
            .accessibilityIdentifier("setup." + name)
    }
}

/// A spin field with arrows; the page keeps the value in its range.
private struct SpinField: View {
    @ObservedObject var model: SetupModel
    let name: String

    var body: some View {
        HStack(spacing: 2) {
            SetupField(model: model, name: name, width: 36)
            Stepper(
                model.label(name),
                onIncrement: { step(1) },
                onDecrement: { step(-1) }
            )
            .labelsHidden()
            .disabled(!model.enabled(name))
        }
    }

    private func step(_ by: Int) {
        let value = Int(model.text(name).trimmingCharacters(in: .whitespaces)) ?? 1
        model.commit(name, String(value + by))
    }
}

/// A line's style pop-up and width, as Grids and Lines set them.
private struct LineStyle: View {
    @ObservedObject var model: SetupModel
    let style: String
    let width: String

    var body: some View {
        SetupPopup(model: model, name: style)
        SpinField(model: model, name: width)
    }
}

/// A color swatch with its name under it.
private struct NamedColor: View {
    @ObservedObject var model: SetupModel
    let shape: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            SetupColorWell(model: model, name: shape, help: label)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .fixedSize()
        }
    }
}

/// How stars and nebulae are drawn.
private struct StarsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("stardisplay")) {
                SetupSegments(model: model, name: "stardisplay")
            }
            if model.shown("Panel7") {
                SetupRow(model.label("Label256")) { TrackSlider(model: model, name: "StarSizeBar") }
                SetupRow(model.label("Label257")) {
                    TrackSlider(model: model, name: "SizeContrastBar")
                }
                SetupRow(model.label("Label262")) {
                    TrackSlider(model: model, name: "StarContrastBar")
                }
                SetupRow(model.label("Label263")) {
                    TrackSlider(model: model, name: "SaturationBar")
                }
                SetupRow("") {
                    ForEach(
                        ["StarButton1", "StarButton2", "StarButton3", "StarButton4"], id: \.self
                    ) {
                        SetupButton(model: model, name: $0)
                    }
                }
            }
            if model.shown("Panel4") {
                SetupRow(model.label("Label258")) {
                    TrackSlider(model: model, name: "StarSizeBar1")
                }
                SetupRow(model.label("Label259")) {
                    TrackSlider(model: model, name: "StarDynBar1")
                }
                SetupRow("") {
                    ForEach(["StarButton5", "StarButton6", "StarButton7"], id: \.self) {
                        SetupButton(model: model, name: $0)
                    }
                }
            }
            if model.shown("Panel5") {
                SetupRow(model.label("Label9")) {
                    SetupPathField(model: model, name: "FileNameEdit1", folders: false)
                    SetupButton(model: model, name: "Button7")
                }
            }
            SetupDivider()
            SetupRow(model.label("nebuladisplay")) {
                SetupSegments(model: model, name: "nebuladisplay")
            }
            SetupDivider()
            SetupRow("") { SetupToggle(model: model, name: "red_moveBox") }
            SetupRow("") { SetupToggle(model: model, name: "antialias") }
            SetupRow("") { SetupToggle(model: model, name: "CheckBox6") }
        }
    }
}

/// Star colors by B−V, the colors of lines and objects, preset schemes and
/// the theme.
private struct ColourPage: View {
    @ObservedObject var model: SetupModel

    /// The page's swatches for lines and objects, and their labels.
    private let items: [(shape: String, label: String)] = [
        ("Shape15", "Label197"), ("Shape16", "Label198"), ("Shape11", "Label193"),
        ("Shape12", "Label194"), ("Shape14", "Label196"), ("Shape26", "Label6"),
        ("Shape27", "Label234"), ("Shape13", "Label195"), ("Shape28", "Label269"),
        ("Shape25", "Label11"), ("Shape17", "Label199"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            GroupTitle(text: model.label("Label189"))
            HStack(alignment: .top, spacing: 14) {
                ForEach(1...7, id: \.self) { index in
                    NamedColor(model: model, shape: "Shape\(index)", label: starRange(index))
                }
            }
            Divider()
            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(minimum: 90), spacing: 10, alignment: .top),
                    count: 6),
                alignment: .leading, spacing: 14
            ) {
                ForEach(items.indices, id: \.self) { index in
                    NamedColor(
                        model: model, shape: items[index].shape,
                        label: model.label(items[index].label))
                }
            }
            Divider()
            SetupForm {
                SetupRow(model.label("GroupBox7")) {
                    ForEach(["BtnDefaultColor", "Button8", "BtnRedColor"], id: \.self) {
                        SetupButton(model: model, name: $0)
                    }
                }
                SetupRow("") {
                    SetupButton(model: model, name: "BtnWBColor")
                    SetupButton(model: model, name: "BtnBWColor")
                }
                SetupRow(model.label("GroupBox6")) {
                    SetupPopup(model: model, name: "ThemeList", maxWidth: 260)
                }
                SetupRow(model.label("GroupNightColor")) {
                    SetupSegments(model: model, name: "GroupNightColor")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The B−V range a star swatch colors, from the page's bounds between
    /// swatches: below the first, between two, or above the last.
    private func starRange(_ index: Int) -> String {
        let bounds = (181...186).map { model.label("Label\($0)") }
        switch index {
        case 1: return "< " + bounds[0]
        case 7: return "> " + bounds[5]
        default: return bounds[index - 2] + " – " + bounds[index - 1]
        }
    }
}

/// Deep-sky object colors by type, and how bright they are drawn.
private struct DeepSkyColourPage: View {
    @ObservedObject var model: SetupModel

    private let types = [
        "Ast", "OCl", "GCl", "PNe", "DN", "EN", "RN", "SN", "Gxy", "GxyCl", "Q", "GL", "NE",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SetupForm {
                SetupRow(model.label("lblDSOCScheme")) {
                    SetupPopup(model: model, name: "lstDSOCScheme", maxWidth: 260)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            GroupTitle(text: model.label("gbDSOCOverrides"))
            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(), spacing: 24, alignment: .leading), count: 2),
                alignment: .leading, spacing: 10
            ) {
                ForEach(types, id: \.self) { type in
                    HStack(spacing: 8) {
                        SetupColorWell(model: model, name: "shp" + type)
                        Text(model.label("lbl" + type))
                            .lineLimit(1)
                            .frame(width: 170, alignment: .leading)
                        if model.shown("chkFill" + type) {
                            SetupNSButton(
                                title: model.label("Label13"), identifier: "setup.chkFill" + type,
                                checkbox: true, isOn: model.checked("chkFill" + type).wrappedValue,
                                enabled: model.enabled("chkFill" + type)
                            ) { model.checked("chkFill" + type).wrappedValue = $0 }
                            .fixedSize()
                        }
                    }
                }
            }
            Divider()
            GroupTitle(text: model.label("GroupBox2"))
            SetupForm {
                SetupRow(model.label("Label1")) {
                    Text(model.label("Label3")).foregroundColor(.secondary)
                    TrackSlider(model: model, name: "NebGrayBar", width: 200)
                    Text(model.label("Label4")).foregroundColor(.secondary)
                    Swatch(color: model.color("Shape29"))
                }
                SetupRow(model.label("Label2")) {
                    Text(model.label("Label3")).foregroundColor(.secondary)
                    TrackSlider(model: model, name: "NebBrightBar", width: 200)
                    Text(model.label("Label4")).foregroundColor(.secondary)
                    Swatch(color: model.color("Shape30"))
                }
                SetupRow("") { SetupButton(model: model, name: "DefNebColorButton") }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A color shown, not chosen: the page's preview.
private struct Swatch: View {
    let color: Color?

    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(color ?? Color.clear)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.secondary.opacity(0.6)))
            .frame(width: 44, height: 22)
    }
}

/// The sky's color: automatic through the day, or fixed.
private struct SkyColourPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SetupForm {
                SetupRow(model.label("skycolorbox")) {
                    SetupSegments(model: model, name: "skycolorbox")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            if model.shown("Panel2") {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        ForEach(18...24, id: \.self) { index in
                            SetupColorWell(model: model, name: "Shape\(index)")
                        }
                    }
                    HStack {
                        Text(model.label("Label202"))
                        Spacer()
                        Text(model.label("Label205"))
                        Spacer()
                        Text(model.label("Label208"))
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(width: 7 * 44 + 6 * 10)
                }
            }
            HStack(spacing: 10) {
                Text(model.label("Label5") + ":")
                SetupColorWell(model: model, name: "Shape8")
            }
            SetupButton(model: model, name: "Button3")
        }
    }
}

private struct GridsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("GroupBox10")) {
                SetupToggle(model: model, name: "CGrid")
            }
            SetupRow("") { LineStyle(model: model, style: "GridStyle", width: "LineWidthGrid") }
            SetupRow("") { SetupToggle(model: model, name: "EqGrid") }
            SetupRow("") {
                LineStyle(model: model, style: "EqGridStyle", width: "LineWidthEqGrid")
            }
            SetupRow("") { SetupToggle(model: model, name: "GridNum") }
            SetupRow("") { SetupToggle(model: model, name: "CenterDecGridNum") }
            SetupRow("") { SetupToggle(model: model, name: "CheckBox8") }
            SetupRow("") { SetupToggle(model: model, name: "MeridianWideLine") }
            SetupRow("") { SetupToggle(model: model, name: "OnlyMeridian") }
            SetupDivider()
            SetupRow(model.label("GroupBox12")) {
                SetupToggle(model: model, name: "ShowEquator")
            }
            SetupRow("") { SetupToggle(model: model, name: "ecliptic") }
            SetupRow("") {
                LineStyle(model: model, style: "EclipticStyle", width: "LineWidthEcliptic")
            }
            SetupRow("") { SetupToggle(model: model, name: "galactic") }
            SetupRow("") { LineStyle(model: model, style: "GalEqStyle", width: "LineWidthGalEq") }
        }
    }
}

private struct LinesPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("GroupBox1")) { SetupToggle(model: model, name: "Constl") }
            SetupRow("") { LineStyle(model: model, style: "CFStyle", width: "LineWidthConstL") }
            SetupRow("") {
                SetupPathField(model: model, name: "ConstlFile", folders: false, width: 300)
            }
            SetupDivider()
            SetupRow(model.label("GroupBox3")) { SetupToggle(model: model, name: "Constb") }
            SetupRow("") { LineStyle(model: model, style: "CBStyle", width: "LineWidthConstB") }
            SetupRow("") {
                SetupPathField(model: model, name: "ConstbFile", folders: false, width: 300)
            }
            SetupDivider()
            SetupRow(model.label("GroupBox11")) { SetupToggle(model: model, name: "ShowLines") }
            SetupRow("") {
                SetupToggle(model: model, name: "DSLsurface")
                SetupColorWell(model: model, name: "ShowLineShape")
                Text(model.label("Label10")).foregroundColor(.secondary)
            }
            SetupRow("") { SetupToggle(model: model, name: "SurfaceBlure") }
            SetupRow(model.label("Transparency")) {
                TrackSlider(model: model, name: "SurfaceAlpha", width: 200)
            }
            SetupDivider()
            SetupRow(model.label("GroupBox4")) { SetupToggle(model: model, name: "milkyway") }
            SetupRow("") { SetupToggle(model: model, name: "fillmilkyway") }
            SetupRow("") { SetupToggle(model: model, name: "linemodemilkyway") }
            SetupDivider()
            SetupRow(model.label("GroupBox8")) {
                SetupToggle(model: model, name: "DrawPmBox")
                Text(model.label("Label8"))
                SetupField(model: model, name: "DrawPMy", width: 60)
                Text(model.label("Label68"))
            }
        }
    }
}

/// One kind of label: shown, how much fainter, size, color and rotation.
private struct LabelKind {
    let show: String
    let magnitude: (field: String, arrows: String)?
    let size: (field: String, arrows: String)
    let color: String
    let rotation: (field: String, arrows: String)
}

private struct LabelsPage: View {
    @ObservedObject var model: SetupModel

    private let kinds: [LabelKind] = [
        LabelKind(
            show: "showlabelStar", magnitude: ("Edit1", "labelmagStar"),
            size: ("Edit6", "labelSizeStar"), color: "labelcolorStar",
            rotation: ("Edit15", "labelRotStar")),
        LabelKind(
            show: "showlabelVar", magnitude: ("Edit2", "labelmagVar"),
            size: ("Edit7", "labelsizeVar"), color: "labelcolorVar",
            rotation: ("Edit16", "labelRotVar")),
        LabelKind(
            show: "showlabelMult", magnitude: ("Edit3", "labelmagMult"),
            size: ("Edit8", "labelsizeMult"), color: "labelcolorMult",
            rotation: ("Edit17", "labelRotMult")),
        LabelKind(
            show: "showlabelNeb", magnitude: ("Edit4", "labelmagNeb"),
            size: ("Edit9", "labelsizeNeb"), color: "labelcolorNeb",
            rotation: ("Edit18", "labelRotNeb")),
        LabelKind(
            show: "showlabelSol", magnitude: ("Edit5", "labelmagSol"),
            size: ("Edit10", "labelsizeSol"), color: "labelcolorSol",
            rotation: ("Edit19", "labelRotSol")),
        LabelKind(
            show: "showlabelAst", magnitude: ("Edit24", "labelmagAst"),
            size: ("Edit25", "labelsizeAst"), color: "labelcolorAst",
            rotation: ("Edit28", "labelRotAst")),
        LabelKind(
            show: "showlabelCom", magnitude: ("Edit26", "labelmagCom"),
            size: ("Edit27", "labelsizeCom"), color: "labelcolorCom",
            rotation: ("Edit29", "labelRotCom")),
        LabelKind(
            show: "showlabelConst", magnitude: nil, size: ("Edit11", "labelsizeConst"),
            color: "labelcolorConst", rotation: ("Edit20", "labelRotConst")),
        LabelKind(
            show: "showlabelMisc", magnitude: nil, size: ("Edit12", "labelsizeMisc"),
            color: "labelcolorMisc", rotation: ("Edit21", "labelRotMisc")),
        LabelKind(
            show: "ShowLabelChartInfo", magnitude: nil, size: ("Edit13", "labelsizeChartInfo"),
            color: "labelcolorchartinfo", rotation: ("Edit22", "labelRotChartInfo")),
        LabelKind(
            show: "Label15", magnitude: nil, size: ("Edit14", "labelsizeobslist"),
            color: "labelcolorobslist", rotation: ("Edit23", "labelRotobslist")),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 32) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(
                        [
                            "Showlabelall", "DrawAllStarLabel", "LabelLine", "OptLabels",
                            "MagNoDecimal",
                        ],
                        id: \.self
                    ) { SetupToggle(model: model, name: $0) }
                }
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(["ShowChartInfo", "ShowTitle", "CheckBox5", "CheckBox9"], id: \.self) {
                        SetupToggle(model: model, name: $0)
                    }
                }
            }
            SetupForm {
                SetupRow(model.label("MagLabel")) {
                    SetupSegments(model: model, name: "MagLabel")
                    SetupToggle(model: model, name: "DistLabel")
                }
                SetupRow(model.label("constlabel")) {
                    SetupSegments(model: model, name: "constlabel")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Divider()
            table
            SetupButton(model: model, name: "Button9")
        }
    }

    private var rotation: Bool { model.shown("PanelRot") }

    private var table: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Text(model.label("Label14")).frame(width: 190, alignment: .leading)
                Text(model.label("Label237")).frame(width: 90, alignment: .leading)
                Text(model.label("Label255")).frame(width: 70, alignment: .leading)
                Text(model.label("Label252")).frame(width: 50, alignment: .leading)
                if rotation {
                    Text(model.label("Label260")).frame(width: 70, alignment: .leading)
                }
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            ForEach(kinds.indices, id: \.self) { index in
                row(kinds[index])
            }
        }
    }

    private func row(_ kind: LabelKind) -> some View {
        HStack(spacing: 12) {
            Group {
                if kind.show.hasPrefix("Label") {
                    Text(model.label(kind.show))
                } else {
                    SetupToggle(model: model, name: kind.show)
                }
            }
            .frame(width: 190, alignment: .leading)
            Group {
                if let magnitude = kind.magnitude {
                    SetupNumberStepper(
                        model: model, field: magnitude.field, arrows: magnitude.arrows)
                } else {
                    Text("")
                }
            }
            .frame(width: 90, alignment: .leading)
            SetupNumberStepper(model: model, field: kind.size.field, arrows: kind.size.arrows)
                .frame(width: 70, alignment: .leading)
            SetupColorWell(model: model, name: kind.color)
                .frame(width: 50, alignment: .leading)
            if rotation {
                Group {
                    if model.shown(kind.rotation.field) {
                        SetupNumberStepper(
                            model: model, field: kind.rotation.field, arrows: kind.rotation.arrows)
                    } else {
                        Text("")
                    }
                }
                .frame(width: 70, alignment: .leading)
            }
        }
    }
}

/// The chart's fonts: each shows its font, and Choose opens the page's
/// font dialog.
private struct FontsPage: View {
    @ObservedObject var model: SetupModel

    private let fonts: [(label: String, field: String, button: String)] = [
        ("Label121", "gridfont", "SpeedButton1"), ("Label123", "labelfont", "SpeedButton2"),
        ("Label124", "legendfont", "SpeedButton3"), ("Label125", "statusfont", "SpeedButton4"),
        ("Label126", "listfont", "SpeedButton5"), ("Label127", "prtfont", "SpeedButton6"),
        ("Label235", "symbfont", "SpeedButton7"),
    ]

    var body: some View {
        SetupForm {
            ForEach(fonts.indices, id: \.self) { index in
                let font = fonts[index]
                if model.shown(font.field) {
                    SetupRow(model.label(font.label)) {
                        Text(model.text(font.field))
                            .frame(width: 260, alignment: .leading)
                            .lineLimit(1)
                        SetupButton(model: model, name: font.button, title: "Choose…")
                    }
                }
            }
            SetupRow("") { SetupButton(model: model, name: "Button1") }
        }
    }
}

/// A finder's list of circles or rectangles: each can be shown, sized,
/// turned, offset and labelled, and Compute works out a size from an
/// eyepiece or camera for the selected row.
private struct FinderPage: View {
    @ObservedObject var model: SetupModel
    let grid: String
    let title: String
    /// The label column, last: the page's columns are 0 the row number, 1
    /// shown, then sizes, rotation and offset, then the label.
    let last: Int
    let compute: String
    let toggles: [String]
    var note: String?

    var body: some View {
        let columns = Array(2...last)
        VStack(alignment: .leading, spacing: 10) {
            GroupTitle(text: model.label(title))
            HStack(spacing: 10) {
                Text("").frame(width: 30)
                Text("").frame(width: 24)
                ForEach(columns, id: \.self) { column in
                    Text(model.cell(grid, column, 0))
                        .frame(
                            minWidth: width(column), maxWidth: maxWidth(column),
                            alignment: .leading)
                }
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            .padding(.horizontal, 18)
            List(selection: selection) {
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: 10) {
                        Text(model.cell(grid, 0, row))
                            .foregroundColor(.secondary)
                            .frame(width: 30, alignment: .trailing)
                        SetupNSButton(
                            title: "", identifier: "setup.\(grid).\(row)", checkbox: true,
                            isOn: model.cell(grid, 1, row) == "1", enabled: true
                        ) { _ in model.pressCell(grid, 1, row) }
                        .frame(width: 24)
                        ForEach(columns, id: \.self) { column in
                            FinderCell(model: model, grid: grid, column: column, row: row)
                                .frame(
                                    minWidth: width(column), maxWidth: maxWidth(column),
                                    alignment: .leading)
                        }
                    }
                    .tag(row)
                }
            }
            .frame(height: 300)
            HStack {
                Spacer()
                SetupButton(
                    model: model, name: compute, title: model.label(compute) + "…")
            }
            ForEach(toggles, id: \.self) { SetupToggle(model: model, name: $0) }
            if let note = note {
                SetupNote(text: model.label(note))
            }
        }
    }

    /// The last column is the label and takes the room left; the others
    /// hold numbers.
    private func width(_ column: Int) -> CGFloat {
        column == last ? 120 : 80
    }

    private func maxWidth(_ column: Int) -> CGFloat {
        column == last ? .infinity : width(column)
    }

    private var rows: [Int] {
        let count = model.rows(grid)
        return count > 1 ? Array(1..<count) : []
    }

    private var selection: Binding<Int?> {
        Binding(
            get: {
                let row = model.index(grid)
                return row >= 1 ? row : nil
            },
            set: { row in
                if let row = row { model.choice(grid).wrappedValue = row }
            })
    }
}

/// A finder cell, handed to the page when editing ends.
private struct FinderCell: View {
    @ObservedObject var model: SetupModel
    let grid: String
    let column: Int
    let row: Int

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
        .textFieldStyle(RoundedBorderTextFieldStyle())
    }

    private func commit(_ key: String) {
        guard let value = model.drafts.removeValue(forKey: key) else { return }
        model.setCell(grid, column, row, value)
    }
}
