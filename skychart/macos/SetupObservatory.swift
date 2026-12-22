// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// Setup > Observatory on macOS: the Lazarus page fu_config_observatory laid
/// out as a Mac settings window, in two tabs. Names are the page's controls
/// and captions come from the page, so the window follows Celeste's language.
struct ObservatorySetup: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        TabView {
            ObservatoryPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page1")) }
            HorizonPage(model: model)
                .padding(20)
                .tabItem { Text(model.label("Page2")) }
        }
        .padding(16)
        .frame(width: 700, height: 640)
    }
}

/// Where the observatory is: a favourite, its name and coordinates, its
/// time zone, and the world map, where a click moves it.
private struct ObservatoryPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("Label2")) {
                SetupPopup(model: model, name: "ComboBox1", maxWidth: 260)
                SetupButton(model: model, name: "Button6")
                SetupButton(model: model, name: "Button7")
            }
            SetupRow(model.label("Label3")) {
                SetupField(model: model, name: "ObsName", width: 260, alignment: .leading)
            }
            SetupRow(model.label("Latitude")) {
                AngleFields(model: model, degrees: "latdeg", minutes: "latmin", seconds: "latsec")
                SetupSegments(model: model, name: "hemis")
            }
            SetupRow(model.label("Longitude")) {
                AngleFields(
                    model: model, degrees: "longdeg", minutes: "longmin", seconds: "longsec")
                SetupSegments(model: model, name: "long")
            }
            SetupRow(model.label("Altitude")) {
                SetupField(model: model, name: "altmeter", width: 70)
                Text(model.label("Label70"))
            }
            SetupDivider()
            SetupRow(model.label("timezone")) {
                SetupPopup(model: model, name: "TZComboBox", maxWidth: 300)
            }
            SetupRow("") {
                SetupToggle(model: model, name: "CountryTZ")
                SetupPopup(model: model, name: "countrylist", maxWidth: 220)
            }
            SetupDivider()
            SetupRow("") {
                ObservatoryMap(model: model)
            }
            SetupRow("") {
                SetupButton(model: model, name: "Button5")
                SetupButton(model: model, name: "Button8")
                SetupButton(model: model, name: "Obsmap")
            }
        }
    }
}

/// Degrees, minutes and seconds of a latitude or longitude.
private struct AngleFields: View {
    @ObservedObject var model: SetupModel
    let degrees: String
    let minutes: String
    let seconds: String

    var body: some View {
        SetupField(model: model, name: degrees, width: 50)
        Text("°")
        SetupField(model: model, name: minutes, width: 36)
        Text("′")
        SetupField(model: model, name: seconds, width: 44)
        Text("″")
    }
}

/// The observatory's place as fractions of the world map, which runs from
/// 180° west on the left to 180° east, and from the north pole down. The page
/// counts longitude positive to the west, the first item of its pop-up.
@MainActor
enum ObservatoryPlace {
    static func number(_ text: String) -> Double {
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
            ?? 0
    }

    /// An angle from the page's fields, as its handlers read them.
    static func angle(_ model: SetupModel, _ names: [String], south: String) -> Double {
        let degrees = number(model.text(names[0]))
        let value =
            degrees.truncatingRemainder(dividingBy: 1) != 0
            ? degrees
            : degrees + number(model.text(names[1])) / 60 + number(model.text(names[2])) / 3600
        return model.index(south) > 0 ? -value : value
    }

    static func read(_ model: SetupModel) -> CGPoint {
        let latitude = angle(model, ["latdeg", "latmin", "latsec"], south: "hemis")
        let longitude = angle(model, ["longdeg", "longmin", "longsec"], south: "long")
        return CGPoint(x: (180 - longitude) / 360, y: (90 - latitude) / 180)
    }

    /// Moves the observatory to a point of the map, through the page's own
    /// fields: the hemisphere first, then degrees, minutes and seconds, each
    /// applied as leaving the field applies it.
    static func pick(_ model: SetupModel, _ point: CGPoint) {
        let longitude = 180 - 360 * min(max(Double(point.x), 0), 1)
        let latitude = 90 - 180 * min(max(Double(point.y), 0), 1)
        set(model, latitude, ["latdeg", "latmin", "latsec"], south: "hemis")
        set(model, longitude, ["longdeg", "longmin", "longsec"], south: "long")
        model.reload()
    }

    private static func set(
        _ model: SetupModel, _ value: Double, _ names: [String], south: String
    ) {
        let seconds = Int((abs(value) * 3600).rounded())
        model.controls.setIndex(value < 0 ? 1 : 0, of: south)
        model.controls.setText(String(seconds / 3600), of: names[0])
        model.controls.setText(String(seconds % 3600 / 60), of: names[1])
        model.controls.setText(String(seconds % 60), of: names[2])
    }
}

/// Celeste's world map with the observatory marked; a click moves it there.
/// The zoom buttons enlarge the map around the observatory.
private struct ObservatoryMap: View {
    @ObservedObject var model: SetupModel
    let width: CGFloat = 480
    static let zoomKey = "ZoomImage1.zoom"

    var body: some View {
        let height = width / 2
        let zoom = CGFloat(model.numbers[Self.zoomKey] ?? 1)
        let size = CGSize(width: width * zoom, height: height * zoom)
        let place = ObservatoryPlace.read(model)
        // The part of the enlarged map shown, centred on the observatory.
        let left = min(max(place.x * size.width - width / 2, 0), size.width - width)
        let top = min(max(place.y * size.height - height / 2, 0), size.height - height)
        ZStack(alignment: .topLeading) {
            Group {
                if let image = model.picture("ZoomImage1") {
                    Image(nsImage: image).resizable()
                } else {
                    Rectangle().fill(Color.secondary.opacity(0.15))
                }
            }
            .frame(width: size.width, height: size.height)
            Circle()
                .stroke(Color.red, lineWidth: 2)
                .frame(width: 10, height: 10)
                .position(x: place.x * size.width, y: place.y * size.height)
        }
        .frame(width: size.width, height: size.height)
        .offset(x: -left, y: -top)
        .frame(width: width, height: height, alignment: .topLeading)
        .clipped()
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0).onEnded { drag in
                ObservatoryPlace.pick(
                    model,
                    CGPoint(
                        x: (drag.location.x + left) / size.width,
                        y: (drag.location.y + top) / size.height))
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 4).stroke(Color.secondary.opacity(0.4))
        )
        .overlay(zoomButtons(zoom), alignment: .bottomTrailing)
        .accessibilityIdentifier("setup.ZoomImage1")
    }

    private func zoomButtons(_ zoom: CGFloat) -> some View {
        HStack(spacing: 4) {
            Button {
                model.numbers[Self.zoomKey] = Double(max(zoom / 2, 1))
            } label: {
                Image(systemName: "minus.magnifyingglass")
            }
            .disabled(zoom <= 1)
            Button {
                model.numbers[Self.zoomKey] = Double(min(zoom * 2, 4))
            } label: {
                Image(systemName: "plus.magnifyingglass")
            }
            .disabled(zoom >= 4)
        }
        .padding(6)
    }
}

/// The local horizon, its picture, and the atmosphere's effect near it.
private struct HorizonPage: View {
    @ObservedObject var model: SetupModel

    var body: some View {
        SetupForm {
            SetupRow(model.label("GroupBox1")) {
                SetupToggle(model: model, name: "displayhorizon")
            }
            SetupRow("") {
                SetupPathField(model: model, name: "horizonfile", folders: false, width: 300)
            }
            SetupRow("") {
                VStack(alignment: .leading, spacing: 6) {
                    SetupToggle(model: model, name: "fillhorizon")
                    SetupToggle(model: model, name: "ShowHorizon0")
                    SetupToggle(model: model, name: "HorizonRise")
                    SetupToggle(model: model, name: "DarkenHorizon")
                    SetupToggle(model: model, name: "horizonopaque")
                }
            }
            SetupRow("") {
                SetupToggle(model: model, name: "displayhorizonpicture")
            }
            SetupRow("") {
                SetupPathField(
                    model: model, name: "horizonpicturefile", folders: false, width: 300)
            }
            SetupRow("") {
                Text(model.label("Label9") + ":")
                Text(model.label("Label10"))
                SetupField(model: model, name: "picturerotation", width: 60)
                Text(model.label("Label11"))
                SetupField(model: model, name: "pictureelevation", width: 60)
                SetupToggle(model: model, name: "HorizonQuality")
            }
            SetupDivider()
            SetupRow(model.label("refraction")) {
                SetupField(model: model, name: "pressure", width: 70)
                Text(model.label("Label82"))
            }
            SetupRow("") {
                SetupField(model: model, name: "temperature", width: 70)
                Text(model.label("Label83"))
            }
            SetupRow("") {
                SetupField(model: model, name: "humidity", width: 70)
                Text(model.label("Label4"))
            }
            SetupRow("") {
                SetupField(model: model, name: "tlrate", width: 70)
                Text(model.label("Label5"))
            }
            SetupRow("") {
                SetupButton(model: model, name: "RefDefault")
            }
            SetupDivider()
            SetupRow("") {
                SetupToggle(model: model, name: "AirmassMagnitude")
            }
            SetupRow("") {
                SetupToggle(model: model, name: "horizondepression")
            }
            SetupRow("") {
                Text(model.label("Label1"))
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .frame(width: 440, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
