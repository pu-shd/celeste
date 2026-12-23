// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Telescope Settings and SAMP Settings on macOS: the Lazarus page
/// fu_config_system (Setup > General elsewhere) laid out as Mac settings
/// windows. Its other tabs hold options macOS Settings has, so the window
/// shows the one page it was opened at, without tabs: Telescope > Telescope
/// settings opens the telescope page, and SAMP setup the SAMP page.
struct TelescopeSetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        Group {
            if model.index("PageControl1") == sampPage {
                SAMPPage(model: model)
            } else {
                TelescopePage(model: model)
            }
        }
        .padding(24)
        // Tall enough for the longest page, Manual mount or SAMP, so the
        // window keeps its size as the page changes.
        .frame(width: 600, height: 500, alignment: .topLeading)
    }

    /// Page5, the page's last tab.
    private let sampPage = 4
}

/// A group's title, above its rows.
private struct GroupTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.headline)
            .fixedSize()
    }
}

/// How Celeste drives the telescope, and where it may point.
private struct TelescopePage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            GroupTitle(text: model.label("TelescopeSelect"))
            SetupSegments(model: model, name: "TelescopeSelect")
            if model.index("TelescopeSelect") == 1 {
                ManualMount(model: model)
            } else {
                Text(model.label("TelescopeLabel"))
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            GroupTitle(text: model.label("TelescopeLimit"))
            SetupForm {
                LimitRow(model: model, active: "TelLimitDecMaxActive", value: "TelLimitDecMax")
                LimitRow(model: model, active: "TelLimitDecMinActive", value: "TelLimitDecMin")
                LimitRow(model: model, active: "TelLimitHaEActive", value: "TelLimitHaE")
                LimitRow(model: model, active: "TelLimitHaWActive", value: "TelLimitHaW")
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A mount with no driver: the turns of each knob, which the Telescope
/// button counts out to go from one object to the next.
private struct ManualMount: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(model.label("Label7"))
                .font(.callout)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            SetupSegments(model: model, name: "ManualMountType")
            SetupForm {
                if model.index("ManualMountType") == 1 {
                    KnobRow(
                        model: model, axis: "Label8", turns: "TurnsAz", unit: "Label10",
                        revert: "RevertTurnsAz")
                    KnobRow(
                        model: model, axis: "Label9", turns: "TurnsAlt", unit: "Label11",
                        revert: "RevertTurnsAlt")
                } else {
                    KnobRow(
                        model: model, axis: "Label3", turns: "TurnsRa", unit: "Label5",
                        revert: "RevertTurnsRa")
                    KnobRow(
                        model: model, axis: "Label4", turns: "TurnsDec", unit: "Label6",
                        revert: "RevertTurnDec")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// One knob: its turns, their unit, and whether it turns the other way.
private struct KnobRow: View {
    @ObservedObject var model: SetupModel
    let axis: String
    let turns: String
    let unit: String
    let revert: String

    var body: some View {
        SetupRow(model.label(axis)) {
            SetupField(model: model, name: turns, width: 80)
            Text(model.label(unit)).foregroundColor(.secondary).fixedSize()
            SetupToggle(model: model, name: revert)
        }
    }
}

/// A pointing limit: on or off, and where.
private struct LimitRow: View {
    @ObservedObject var model: SetupModel
    let active: String
    let value: String

    var body: some View {
        SetupRow("") {
            SetupToggle(model: model, name: active)
                .frame(minWidth: 200, alignment: .leading)
            SetupField(model: model, name: value, width: 70)
                .disabled(!model.checked(active).wrappedValue)
        }
    }
}

/// What Celeste takes from other programs over SAMP, and whether it asks.
private struct SAMPPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GroupTitle(text: model.label("Label15"))
            Text(model.label("Label16"))
                .font(.callout)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 4) {
                Text(model.label("Label17")).font(.callout).foregroundColor(.secondary)
                Button(model.label("Label18")) {
                    if let url = URL(string: model.label("Label18")) {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(LinkButtonStyle())
                .font(.callout)
            }
            Divider()
            SetupToggle(model: model, name: "CheckBox7")
            Divider()
            // Each kind of data: whether to receive it, then whether to ask
            // first and keep it, which apply only when it is received.
            Received(model: model, receive: "CheckBox4", options: ["CheckBox1"])
            Received(model: model, receive: "CheckBox5", options: ["CheckBox2", "CheckBox9"])
            Received(model: model, receive: "CheckBox6", options: ["CheckBox3", "CheckBox8"])
        }
    }
}

/// One kind of data a SAMP program may send, and its options.
private struct Received: View {
    @ObservedObject var model: SetupModel
    let receive: String
    let options: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SetupToggle(model: model, name: receive)
            ForEach(options, id: \.self) { option in
                SetupToggle(model: model, name: option)
                    .padding(.leading, 20)
            }
        }
    }
}
