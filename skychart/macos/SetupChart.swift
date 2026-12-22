// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Chart Features on macOS, Setup > Chart, coordinates elsewhere: the Lazarus
/// page fu_config_chart laid out as a Mac settings window, in six tabs. Names
/// are the page's controls and captions come from the page, so the window
/// follows Celeste's language.
struct ChartFeaturesSetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        TabView {
            CoordinatesPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page1")) }
            FieldsPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page2")) }
            ProjectionPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page3")) }
            FilterPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page4")) }
            GridPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page5")) }
            ObjectListPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page6")) }
        }
        .padding(16)
        .frame(width: 760, height: 600)
    }
}

/// The chart's coordinate system, and in expert mode its equinox and epoch.
private struct CoordinatesPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("projectiontype")) {
                SetupPopup(model: model, name: "projectiontype")
            }
            SetupRow(model.label("AzimutOrigin")) {
                SetupSegments(model: model, name: "AzimutOrigin")
            }
            if model.shown("PanelCoord") {
                SetupRow(model.label("CoordType")) {
                    SetupPopup(model: model, name: "CoordType", maxWidth: 380)
                }
            }
            SetupRow("") {
                SetupToggle(model: model, name: "ExpertMode")
            }
            if model.shown("PanelExpert") {
                SetupRow(model.label("EquinoxLabel")) {
                    SetupField(model: model, name: "equinox2", width: 80)
                }
                SetupRow(model.label("Label1")) {
                    SetupField(model: model, name: "epoch2", width: 80)
                }
                SetupRow(model.label("ApparentType")) {
                    SetupSegments(model: model, name: "ApparentType")
                }
                SetupRow("") {
                    SetupToggle(model: model, name: "PMBox")
                }
            }
        }
    }
}

/// Fields of vision: the chart's zoom is split into fields 0 to 10, each with
/// its own projection, filters and grid. A field's range is edited as the
/// next field's lower bound, as on the page.
private struct FieldsPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            FieldGrid(
                model: model, fields: Array(0...10), title: model.label("Label106"),
                showsRange: false,
                columns: [(model.label("Label57"), 80), (model.label("Label5"), 80)]
            ) { field, column in
                if column == 1 {
                    return AnyView(Text(FieldRange.bounds(model, field).1 + "°"))
                }
                if field == 0 {
                    return AnyView(Text("0").foregroundColor(.secondary))
                }
                return AnyView(SetupField(model: model, name: "fw\(field - 1)", width: 70))
            }
            SetupButton(model: model, name: "Button1")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The projection each field of vision is drawn in.
private struct ProjectionPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            FieldGrid(
                model: model, fields: Array(0...10), title: model.label("Label165"),
                columns: [(model.label("Label172"), 270)]
            ) { field, _ in
                AnyView(SetupPopup(model: model, name: "ComboBox\(field + 1)", maxWidth: 260))
            }
            SetupToggle(model: model, name: "CheckBox1")
            SetupButton(model: model, name: "Button7")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// Which stars and nebulae each field of vision shows.
private struct FilterPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        HStack(alignment: .top, spacing: 36) {
            VStack(alignment: .leading, spacing: 10) {
                Text(model.label("GroupBox2")).font(.headline)
                SetupToggle(model: model, name: "StarBox")
                if model.shown("Panel4") {
                    SetupToggle(model: model, name: "StarAutoBox")
                    if model.shown("Panel3") {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(model.label("Label110") + ":")
                            SetupField(model: model, name: "fsmagvis", width: 60)
                        }
                    }
                    if model.shown("Panel2") {
                        FieldGrid(
                            model: model, fields: Array(1...10), title: model.label("Label108"),
                            columns: [(model.label("Label109"), 80)]
                        ) { field, _ in
                            AnyView(SetupField(model: model, name: "fsmag\(field - 1)", width: 60))
                        }
                    }
                }
                SetupButton(model: model, name: "Button8")
            }
            VStack(alignment: .leading, spacing: 10) {
                Text(model.label("GroupBox1")).font(.headline)
                SetupToggle(model: model, name: "NebBox")
                if model.shown("Panel5") {
                    FieldGrid(
                        model: model, fields: Array(1...10), title: model.label("Label112"),
                        showsRange: false,
                        columns: [(model.label("Label48"), 90), (model.label("Label49"), 110)]
                    ) { field, column in
                        let kind = column == 0 ? "fmag" : "fdim"
                        return AnyView(
                            SetupField(model: model, name: "\(kind)\(field - 1)", width: 60))
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        SetupToggle(model: model, name: "BigNebBox")
                        SetupField(model: model, name: "fBigNebLimit", width: 50)
                        Text(model.label("BigNebUnit"))
                    }
                    SetupToggle(model: model, name: "MessierBox")
                    SetupToggle(model: model, name: "BrightMagBox")
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// Grid spacing in each field of vision, and the compass rose.
private struct GridPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        let minimum = model.controls.minimum(of: "TrackBar1")
        let low = Double(minimum)
        let high = Double(max(model.controls.maximum(of: "TrackBar1"), minimum + 1))
        VStack(alignment: .leading, spacing: 14) {
            FieldGrid(
                model: model, fields: Array(0...10), title: model.label("Label160"),
                columns: [(model.label("Label176"), 130), (model.label("Label175"), 130)]
            ) { field, column in
                AnyView(
                    SetupAngleField(
                        model: model, name: "RaDec\(field + (column == 0 ? 1 : 12))",
                        hours: column == 1))
            }
            SetupDivider()
            HStack(alignment: .center, spacing: 16) {
                SetupToggle(model: model, name: "CheckBox13")
                Text(model.label("Label4"))
                Slider(value: model.position("TrackBar1"), in: low...high)
                    .frame(width: 160)
                    .disabled(!model.enabled("TrackBar1"))
                    .accessibilityIdentifier("setup.TrackBar1")
            }
            HStack(spacing: 16) {
                SetupToggle(model: model, name: "CheckBox2")
                Spacer()
                SetupButton(model: model, name: "Button2")
            }
            .frame(width: 560)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The kinds of object the object list takes.
private struct ObjectListPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("GroupBox5")) {
                VStack(alignment: .leading, spacing: 8) {
                    SetupToggle(model: model, name: "liststar")
                    SetupToggle(model: model, name: "listneb")
                    SetupToggle(model: model, name: "listpla")
                    SetupToggle(model: model, name: "listvar")
                    SetupToggle(model: model, name: "listdbl")
                }
            }
        }
    }
}

/// The range in degrees of each field of vision, as the page writes it in
/// its hidden labels fv0 to fv10 ("2: 1.0 - 2.0").
@MainActor
enum FieldRange {
    static func bounds(_ model: SetupModel, _ field: Int) -> (String, String) {
        let caption = model.text("fv\(field)")
        let range = caption.split(separator: ":", maxSplits: 1).last.map(String.init) ?? ""
        let ends = range.components(separatedBy: " - ").map(short)
        return ends.count == 2 ? (ends[0], ends[1]) : ("", "")
    }

    /// A bound as a short number: 0.5, 10, 360.
    static func short(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard let value = Double(trimmed.replacingOccurrences(of: ",", with: ".")) else {
            return trimmed
        }
        return value == value.rounded() ? String(Int(value)) : String(format: "%g", value)
    }

    static func text(_ model: SetupModel, _ field: Int) -> String {
        let (lower, upper) = bounds(model, field)
        return lower.isEmpty ? "" : "\(lower)°–\(upper)°"
    }
}

/// A table with a row per field of vision: its number, its range, and the
/// page's controls for it in columns of fixed width under their captions.
private struct FieldGrid: View {
    @ObservedObject var model: SetupModel
    let fields: [Int]
    let title: String
    var showsRange = true
    let columns: [(String, CGFloat)]
    let cell: (Int, Int) -> AnyView

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .bottom, spacing: 12) {
                Text(title)
                    .frame(width: 70, alignment: .trailing)
                    .fixedSize(horizontal: false, vertical: true)
                if showsRange {
                    Text("").frame(width: 80)
                }
                ForEach(columns.indices, id: \.self) { column in
                    Text(columns[column].0)
                        .frame(width: columns[column].1, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            ForEach(fields, id: \.self) { field in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(field)")
                        .frame(width: 70, alignment: .trailing)
                    if showsRange {
                        Text(FieldRange.text(model, field))
                            .foregroundColor(.secondary)
                            .frame(width: 80, alignment: .leading)
                    }
                    ForEach(columns.indices, id: \.self) { column in
                        cell(field, column)
                            .frame(width: columns[column].1, alignment: .leading)
                    }
                }
            }
        }
    }
}
