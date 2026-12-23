// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Telescope Connection on macOS: the Lazarus form pu_mount (Telescope
/// interface elsewhere) laid out as a Mac window. The form's controls stay,
/// hidden, and drive the mount; the view reads them twice a second for the
/// position, the lights and the messages.
struct TelescopeConnectionSetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            InterfaceHeader(model: model)
            if model.index("PageControl1") == indiPage {
                IndiFields(model: model)
            } else {
                AlpacaFields(model: model)
            }
            Divider()
            MountPosition(model: model)
            TabView {
                Handpad(model: model)
                    .padding(12)
                    .tabItem { Text(model.label("HandpadTitle")) }
                ObservatoryFields(model: model)
                    .padding(12)
                    .tabItem { Text(model.label("Observatory")) }
                SetupMessages(model: model, name: "Memomsg")
                    .padding(12)
                    .tabItem { Text(model.label("Log")) }
            }
            .frame(height: 190)
            Divider()
            BottomBar(model: model)
        }
        .padding(20)
        .frame(width: 580, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// PageControl1's INDI page; ASCOM Local, page 0, is for Windows.
    private let indiPage = 2
}

/// The interface, and whether the mount is connected.
private struct InterfaceHeader: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        HStack(alignment: .center) {
            // The interface cannot change while connected.
            Picker("", selection: model.choice("PageControl1")) {
                Text(model.label("ASCOMRemote")).tag(1)
                Text(model.label("INDIpage")).tag(2)
            }
            .labelsHidden()
            .pickerStyle(SegmentedPickerStyle())
            .fixedSize()
            .disabled(!model.enabled("ButtonConnect"))
            .accessibilityIdentifier("setup.PageControl1")
            Spacer()
            Light(model: model, name: "led")
            Text(model.label(connected ? "StatusConnected" : "StatusDisconnected"))
                .foregroundColor(.secondary)
                .fixedSize()
                .accessibilityIdentifier("setup.status")
        }
    }

    private var connected: Bool { model.enabled("ButtonDisconnect") }
}

/// A light the form shows as a colored shape: connected, tracking, parked.
private struct Light: View {
    @ObservedObject var model: SetupModel
    let name: String

    var body: some View {
        Circle()
            .fill(model.color(name) ?? Color.secondary)
            .overlay(Circle().stroke(Color.black.opacity(0.2)))
            .frame(width: 10, height: 10)
            .accessibilityHidden(true)
    }
}

/// An Alpaca server: found on the network, or typed in.
private struct AlpacaFields: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("Label35")) {
                SetupPopup(model: model, name: "ARestProtocol")
                SetupField(model: model, name: "ARestHost", width: 200, alignment: .leading)
                Text(model.label("Label36")).fixedSize()
                SetupField(model: model, name: "ARestPort", width: 60)
            }
            SetupRow(model.label("Label3").trimmingCharacters(in: ["/"])) {
                SetupField(model: model, name: "ARestDevice", width: 40)
            }
            SetupRow("") {
                SetupButton(model: model, name: "BtnDiscover")
                SetupPopup(model: model, name: "AlpacaMountList", maxWidth: 240)
                Text(model.label("Label5")).fixedSize()
                SetupField(model: model, name: "AlpacaDiscoveryPort", width: 60)
            }
            if model.shown("PanelCredential") {
                SetupRow(model.label("Label39")) {
                    SetupField(model: model, name: "ARestUser", width: 140, alignment: .leading)
                    SetupSecureField(model: model, name: "ARestPass", width: 140)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// An INDI server and the mount's driver on it.
private struct IndiFields: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("Label75").trimmingCharacters(in: .whitespaces)) {
                SetupField(model: model, name: "IndiServerHost", width: 200, alignment: .leading)
                Text(model.label("Label130")).fixedSize()
                SetupField(model: model, name: "IndiServerPort", width: 60)
            }
            SetupRow(model.label("Label260")) {
                SetupPopup(model: model, name: "MountIndiDevice", maxWidth: 240)
                SetupButton(model: model, name: "BtnGet")
                SetupButton(model: model, name: "BtnIndiGui")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Where the mount points, and its tracking and parking.
private struct MountPosition: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 16) {
                Reading(model: model, label: "LabelAlpha", value: "pos_x")
                Reading(model: model, label: "LabelDelta", value: "pos_y")
                if model.checked("ShowAltAz").wrappedValue {
                    Reading(model: model, label: "Label11", value: "az_x")
                    Reading(model: model, label: "Label12", value: "alt_y")
                }
            }
            HStack(spacing: 12) {
                SetupToggle(model: model, name: "ShowAltAz")
                Spacer()
                Text(model.label("Label1").trimmingCharacters(in: [" ", ":"]))
                    .fixedSize()
                SetupPopup(model: model, name: "ReadIntBox")
            }
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    Light(model: model, name: "trackingled")
                    SetupButton(model: model, name: "ButtonTracking")
                }
                HStack(spacing: 6) {
                    Light(model: model, name: "parkled")
                    SetupButton(model: model, name: "ButtonPark")
                }
                Spacer()
                SetupButton(model: model, name: "ButtonAbort")
            }
        }
    }
}

/// One coordinate the mount reports.
private struct Reading: View {
    @ObservedObject var model: SetupModel
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(model.label(label).trimmingCharacters(in: .whitespaces))
                .foregroundColor(.secondary)
                .fixedSize()
            Text(model.text(value).isEmpty ? "–" : model.text(value))
                .font(.system(.body, design: .monospaced))
                .frame(minWidth: 96, alignment: .leading)
                .accessibilityIdentifier("setup." + value)
        }
    }
}

/// Moves the mount while an arrow is held, for a mount that can move each
/// axis.
private struct Handpad: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        if model.shown("Handpad") {
            HStack(alignment: .center, spacing: 28) {
                VStack(spacing: 4) {
                    Arrow(model: model, name: "ArrowUp", symbol: "arrowtriangle.up.fill")
                    HStack(spacing: 4) {
                        Arrow(model: model, name: "ArrowLeft", symbol: "arrowtriangle.left.fill")
                        SetupNSButton(
                            title: model.label("ArrowStop"), identifier: "setup.ArrowStop",
                            checkbox: false, isOn: false, enabled: model.enabled("ArrowStop")
                        ) { _ in model.press("ArrowStop") }
                        .frame(width: 44)
                        Arrow(model: model, name: "ArrowRight", symbol: "arrowtriangle.right.fill")
                    }
                    Arrow(model: model, name: "ArrowDown", symbol: "arrowtriangle.down.fill")
                }
                SetupForm {
                    SetupRow(model.label("Label4")) {
                        SetupPopup(model: model, name: "AxisRates")
                    }
                    SetupRow(model.label("FlipTitle")) {
                        Picker("", selection: model.choice("FlipNS")) {
                            Image(systemName: "arrow.up").tag(0)
                            Image(systemName: "arrow.down").tag(1)
                        }
                        .labelsHidden()
                        .pickerStyle(SegmentedPickerStyle())
                        .fixedSize()
                        .accessibilityIdentifier("setup.FlipNS")
                    }
                }
                .fixedSize()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Text(model.label("HandpadNote"))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// A handpad arrow: the mount moves while it is held down.
private struct Arrow: View {
    @ObservedObject var model: SetupModel
    let name: String
    let symbol: String

    var body: some View {
        let held = model.held(name)
        Image(systemName: symbol)
            .font(.system(size: 14))
            .foregroundColor(held ? .white : .primary)
            .frame(width: 36, height: 28)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(held ? Color.accentColor : Color(NSColor.controlColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6).stroke(Color(NSColor.separatorColor))
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in model.hold(name, down: true) }
                    .onEnded { _ in model.hold(name, down: false) }
            )
            .opacity(model.enabled(name) ? 1 : 0.4)
            .accessibilityElement()
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("setup." + name)
    }
}

/// The observatory the mount reports, and setting the mount's time and place.
private struct ObservatoryFields: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 16) {
                Reading(model: model, label: "Label15", value: "lat")
                Reading(model: model, label: "Label16", value: "long")
                Reading(model: model, label: "Label2", value: "elev")
            }
            HStack(spacing: 8) {
                SetupButton(model: model, name: "ButtonSetLocation")
                SetupButton(model: model, name: "ButtonGetLocation")
                SetupButton(model: model, name: "ButtonSetTime")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The window's options, and connecting.
private struct BottomBar: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                // Available once this telescope has connected.
                SetupToggle(model: model, name: "cbAutoconnect")
                SetupToggle(model: model, name: "CheckBoxOnTop")
            }
            Spacer()
            SetupButton(model: model, name: "ButtonHelp")
            SetupButton(model: model, name: "ButtonHide")
            if model.enabled("ButtonDisconnect") {
                SetupButton(model: model, name: "ButtonDisconnect")
            } else {
                SetupButton(model: model, name: "ButtonConnect")
            }
        }
    }
}
