// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Setup > Date / time on macOS: the Lazarus page fu_config_time laid out as a
/// Mac settings window, in four tabs, named Date, Time, & Calendar. The last
/// tab holds the calendar's one setting, in a field cu_setup_calendar.pas
/// adds to the page. Names are the page's controls and captions come from
/// the page, so the window follows Celeste's language.
struct DateTimeSetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        TabView {
            DateTimePage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page1")) }
            SimulationPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page2")) }
            AnimationPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page3")) }
            CalendarPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("CalendarTab")) }
        }
        .padding(16)
        .frame(width: 660, height: 560)
    }
}

/// The date and time the chart shows, its time zone, and how it follows the
/// clock, ΔT, and the start of the Gregorian calendar.
private struct DateTimePage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("Label140")) {
                SetupStepperField(model: model, name: "d_yearEdit", arrows: "d_year", width: 64)
                SetupStepperField(model: model, name: "d_monthEdit", arrows: "d_month")
                SetupStepperField(model: model, name: "d_dayEdit", arrows: "d_day")
                SetupSegments(model: model, name: "ADBC")
            }
            SetupRow(model.label("Label137")) {
                SetupStepperField(model: model, name: "t_hourEdit", arrows: "t_hour")
                SetupStepperField(model: model, name: "t_minEdit", arrows: "t_min")
                SetupStepperField(model: model, name: "t_secEdit", arrows: "t_sec")
            }
            SetupRow("") {
                SetupNote(text: model.text("UTLabel"))
            }
            SetupRow(model.label("Label11")) {
                SetupPopup(model: model, name: "TZComboBox", maxWidth: 300)
            }
            SetupRow("") {
                SetupNote(text: model.text("tzLabel"))
            }
            SetupRow(model.label("Label1")) {
                SetupField(model: model, name: "JDEdit", width: 140)
                Button {
                    model.press("BitBtn1")
                } label: {
                    Image(systemName: "calendar")
                }
                .help("Calendar")
                .disabled(!model.enabled("BitBtn1"))
                .accessibilityIdentifier("setup.BitBtn1")
            }
            SetupRow("") {
                SetupButton(model: model, name: "BitBtn4")
                SetupButton(model: model, name: "Button8")
                SetupButton(model: model, name: "Button5")
                SetupButton(model: model, name: "Button6")
            }
            SetupDivider()
            SetupRow("") {
                SetupToggle(model: model, name: "CheckBox1")
            }
            SetupRow("") {
                SetupToggle(model: model, name: "CheckBox2")
                SetupField(model: model, name: "LongEdit2", width: 50)
                Text(model.label("Label142"))
            }
            SetupDivider()
            SetupRow(model.label("Label135")) {
                Text(model.text("Tdt_Ut") + " " + model.label("Label136"))
                    .foregroundColor(.secondary)
            }
            SetupRow("") {
                SetupToggle(model: model, name: "CheckBox4")
                SetupField(model: model, name: "dt_ut", width: 110)
                Text(model.label("Label136"))
            }
            SetupRow("") {
                Text(model.label("Label150"))
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .frame(width: 440, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !model.label("dterr").isEmpty && model.shown("dterr") {
                SetupRow("") {
                    SetupNote(text: model.label("dterr"))
                }
            }
            // Its long label would widen the label column for every row.
            SetupRow("") {
                Text(model.label("Label12") + ":")
                SetupField(model: model, name: "GregY", width: 56)
                SetupField(model: model, name: "GregM", width: 36)
                SetupField(model: model, name: "GregD", width: 36)
                SetupButton(model: model, name: "ButtonDefGreg")
            }
        }
    }
}

/// Steps of a simulation and how the objects' paths are drawn and labelled.
private struct SimulationPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("Label179")) {
                SetupStepperField(model: model, name: "nbstep", arrows: "UpDown1", width: 56)
            }
            SetupRow(SetupModel.plain(model.label("Label178")).capitalizedFirst) {
                SetupStepperField(model: model, name: "stepsize", arrows: "UpDown2", width: 56)
                SetupPopup(model: model, name: "stepunit")
                SetupButton(model: model, name: "stepreset")
            }
            SetupDivider()
            SetupRow("") {
                Text(model.label("Label56"))
            }
            SetupRow("") {
                SetupChecks(model: model, name: "SimObj", columns: 3, width: 420)
            }
            SetupRow("") {
                SetupButton(model: model, name: "AllSim")
                SetupButton(model: model, name: "NoSim")
            }
            if model.shown("PanelAst") {
                SetupRow(simItem("Asteroid", index: model.items("SimObj").count - 3)) {
                    SetupField(
                        model: model, name: "AsteroidFilter", width: 120, alignment: .leading)
                    SetupButton(model: model, name: "btnAstFilter")
                    SetupPopup(model: model, name: "AsteroidList")
                }
            }
            if model.shown("PanelCom") {
                SetupRow(simItem("Comet", index: model.items("SimObj").count - 2)) {
                    SetupField(model: model, name: "CometFilter", width: 120, alignment: .leading)
                    SetupButton(model: model, name: "btnCometFilter")
                    SetupPopup(model: model, name: "CometList")
                }
            }
            if model.shown("PanelBody") {
                SetupRow(model.label("Label13")) {
                    SetupPopup(model: model, name: "SPKbox")
                }
            }
            SetupDivider()
            SetupRow("") {
                SetupToggle(model: model, name: "stepline")
            }
            SetupRow("") {
                SetupToggle(model: model, name: "stepmark")
            }
            SetupRow(model.label("RadioGroup1")) {
                SetupPopup(model: model, name: "RadioGroup1")
                if model.index("RadioGroup1") == 4 {
                    SetupField(model: model, name: "LongEdit1", width: 50)
                }
            }
            SetupRow(model.label("CheckGroup1")) {
                SetupChecks(model: model, name: "CheckGroup1", columns: 3, width: 360)
            }
            SetupRow(model.label("CheckGroup2")) {
                SetupChecks(model: model, name: "CheckGroup2", columns: 6, width: 420)
            }
        }
    }

    /// An object's name from the list of objects, or Fallback.
    private func simItem(_ fallback: String, index: Int) -> String {
        let items = model.items("SimObj")
        return items.indices.contains(index) ? SetupModel.plain(items[index]) : fallback
    }
}

/// How fast an animation runs and how it is recorded to a movie.
private struct AnimationPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        let minimum = model.controls.minimum(of: "TrackBar1")
        let low = Double(minimum)
        let high = Double(max(model.controls.maximum(of: "TrackBar1"), minimum + 1))
        SetupForm {
            SetupRow(model.label("Label2")) {
                Slider(value: model.position("TrackBar1"), in: low...high)
                    .frame(width: 260)
                    .accessibilityIdentifier("setup.TrackBar1")
            }
            SetupDivider()
            SetupRow("") {
                SetupToggle(model: model, name: "CheckBox3")
            }
            SetupRow(model.label("Label3")) {
                SetupPathField(model: model, name: "DirectoryEdit1", folders: true)
            }
            SetupRow(model.label("Label4")) {
                SetupField(model: model, name: "Edit1", width: 160, alignment: .leading)
            }
            SetupRow(model.label("Label9")) {
                SetupField(model: model, name: "Edit5", width: 70, alignment: .leading)
            }
            SetupRow(model.label("Label5")) {
                SetupStepperField(model: model, name: "fpsedit", arrows: "UpDown3", width: 44)
            }
            SetupRow(model.label("Label7")) {
                SetupPopup(model: model, name: "ComboBox1")
                SetupField(model: model, name: "Edit3", width: 56)
                Text(model.label("Label8"))
                SetupField(model: model, name: "Edit4", width: 56)
            }
            SetupRow(model.label("Label6")) {
                SetupField(model: model, name: "Edit2", width: 320, alignment: .leading)
            }
            SetupRow(model.label("Label10")) {
                SetupPathField(model: model, name: "FileNameEdit1", folders: false)
            }
            SetupRow("") {
                SetupButton(model: model, name: "Button9")
            }
        }
    }
}

/// The height of the calendar's graphs, from Setup > Calendar.
private struct CalendarPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(model.label("CalendarGroup"))
                .font(.headline)
                .fixedSize()
            SetupForm {
                SetupRow(model.label("CalendarHeightLabel")) {
                    SetupField(model: model, name: "CalGraphHeight", width: 60)
                    SetupNote(text: "100–500")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
    }
}

extension String {
    /// "every" as a row label: "Every".
    fileprivate var capitalizedFirst: String {
        guard let first = first else { return self }
        return first.uppercased() + dropFirst()
    }
}
